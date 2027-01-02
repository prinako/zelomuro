// SPDX-License-Identifier: Apache-2.0
use aes_gcm::{
    aead::{Aead, KeyInit, Payload},
    Aes256Gcm, Nonce,
};
use rand::RngCore;
use rusqlite::{params, Connection, OptionalExtension};
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::Path;
use zeroize::Zeroize;

use crate::schema::SCHEMA_SQL;

pub const DEFAULT_KEPT_DAYS: i64 = 30;
const DAY_MS: i64 = 86_400_000;
const MAGIC_HEADER: &[u8; 4] = b"ZMDB";

/// AES-256-GCM envelope codec keyed by Zelomuro's AndroidKeyStore-wrapped DEK.
/// Used to encrypt/decrypt the monitoring SQLite snapshot on disk so no plaintext
/// monitoring records ever sit at rest when the store is sealed.
pub struct EncryptedBlobCodec {
    key: [u8; 32],
}

impl Drop for EncryptedBlobCodec {
    fn drop(&mut self) {
        self.key.zeroize();
    }
}

impl EncryptedBlobCodec {
    pub fn new(key: [u8; 32]) -> Self {
        Self { key }
    }

    pub fn encrypt(&self, aad: &[u8], plaintext: &[u8]) -> Result<Vec<u8>, String> {
        let cipher = Aes256Gcm::new_from_slice(&self.key).map_err(|e| e.to_string())?;
        let mut nonce_bytes = [0u8; 12];
        rand::thread_rng().fill_bytes(&mut nonce_bytes);
        let ct = cipher
            .encrypt(
                Nonce::from_slice(&nonce_bytes),
                Payload {
                    msg: plaintext,
                    aad,
                },
            )
            .map_err(|e| e.to_string())?;
        let mut out = Vec::with_capacity(4 + 12 + ct.len());
        out.extend_from_slice(MAGIC_HEADER);
        out.extend_from_slice(&nonce_bytes);
        out.extend_from_slice(&ct);
        Ok(out)
    }

    pub fn decrypt(&self, aad: &[u8], blob: &[u8]) -> Result<Vec<u8>, String> {
        if blob.len() < 4 + 12 + 16 || &blob[..4] != MAGIC_HEADER {
            return Err("invalid encrypted database header".into());
        }
        let cipher = Aes256Gcm::new_from_slice(&self.key).map_err(|e| e.to_string())?;
        let nonce = Nonce::from_slice(&blob[4..16]);
        cipher
            .decrypt(
                nonce,
                Payload {
                    msg: &blob[16..],
                    aad,
                },
            )
            .map_err(|_| "encrypted database authentication failed".into())
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AccessRow {
    pub t: i64,
    pub end_t: i64,
    pub op: String,
    pub uid: i32,
    pub pkg: String,
    pub attr: String,
    pub count: i64,
    pub state: String,
    pub screen: bool,
    pub result: String,
    pub proxied: bool,
    pub source: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConnectionRow {
    pub t: i64,
    pub end_t: i64,
    pub uid: i32,
    pub proto: String,
    pub addr: String,
    pub port: u16,
    pub count: i64,
    pub state: String,
    pub screen: bool,
    pub sent: i64,
    pub received: i64,
    pub sent_unattended: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DnsRow {
    pub t: i64,
    pub end_t: i64,
    pub uid: i32,
    pub domain: String,
    pub qtype: i32,
    pub answers: String,
    pub rcode: i32,
    pub count: i64,
}

pub struct AnalyticsStore {
    pub(crate) conn: Connection,
}

impl AnalyticsStore {
    pub fn open_in_memory() -> Result<Self, String> {
        let conn = Connection::open_in_memory().map_err(|e| e.to_string())?;
        conn.execute_batch(SCHEMA_SQL).map_err(|e| e.to_string())?;
        Ok(Self { conn })
    }

    pub fn open_file(path: impl AsRef<Path>) -> Result<Self, String> {
        if let Some(parent) = path.as_ref().parent() {
            fs::create_dir_all(parent).map_err(|e| e.to_string())?;
        }
        let conn = Connection::open(path).map_err(|e| e.to_string())?;
        conn.execute_batch("PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL;")
            .map_err(|e| e.to_string())?;
        conn.execute_batch(SCHEMA_SQL).map_err(|e| e.to_string())?;
        Ok(Self { conn })
    }

    /// Exports the SQLite DB to an AES-256-GCM encrypted snapshot file (atomic write).
    pub fn save_encrypted(&self, enc_path: impl AsRef<Path>, key: [u8; 32]) -> Result<(), String> {
        let bytes = self
            .conn
            .serialize(rusqlite::DatabaseName::Main)
            .map_err(|e| e.to_string())?;
        let codec = EncryptedBlobCodec::new(key);
        let blob = codec.encrypt(b"zelomuro_monitor_db_v1", &bytes)?;
        let tmp = enc_path.as_ref().with_extension("enc.tmp");
        fs::write(&tmp, &blob).map_err(|e| e.to_string())?;
        fs::rename(&tmp, enc_path.as_ref()).map_err(|e| e.to_string())?;
        Ok(())
    }

    /// Opens an in-memory SQLite store hydrated from an AES-256-GCM encrypted snapshot file.
    pub fn load_encrypted(enc_path: impl AsRef<Path>, key: [u8; 32]) -> Result<Self, String> {
        if !enc_path.as_ref().exists() {
            return Self::open_in_memory();
        }
        let blob = fs::read(enc_path.as_ref()).map_err(|e| e.to_string())?;
        let codec = EncryptedBlobCodec::new(key);
        let mut plaintext = codec.decrypt(b"zelomuro_monitor_db_v1", &blob)?;
        let mut conn = Connection::open_in_memory().map_err(|e| e.to_string())?;
        let sz = plaintext.len();
        let raw_ptr = unsafe { rusqlite::ffi::sqlite3_malloc64(sz as u64) as *mut u8 };
        if raw_ptr.is_null() {
            plaintext.zeroize();
            return Err("sqlite3_malloc64 failed".into());
        }
        unsafe {
            std::ptr::copy_nonoverlapping(plaintext.as_ptr(), raw_ptr, sz);
        }
        plaintext.zeroize();
        let nonnull = std::ptr::NonNull::new(raw_ptr).ok_or_else(|| "null sqlite buffer".to_string())?;
        let owned = unsafe { rusqlite::serialize::OwnedData::from_raw_nonnull(nonnull, sz) };
        conn.deserialize(rusqlite::DatabaseName::Main, owned, false)
            .map_err(|e| e.to_string())?;
        conn.execute_batch(SCHEMA_SQL).map_err(|e| e.to_string())?;
        Ok(Self { conn })
    }

    /// Zero-overwrites and deletes an encrypted DB snapshot file (crypto-erasure).
    pub fn wipe_file(path: impl AsRef<Path>) -> Result<(), String> {
        let p = path.as_ref();
        if p.exists() {
            if let Ok(meta) = fs::metadata(p) {
                let zeros = vec![0u8; (meta.len() as usize).min(1024 * 1024)];
                let _ = fs::write(p, &zeros);
            }
            fs::remove_file(p).map_err(|e| e.to_string())?;
        }
        Ok(())
    }

    pub fn insert_access(&self, r: &AccessRow) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO access (t, end_t, op, uid, pkg, attr, count, state, screen, result, proxied, source)
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12)
                 ON CONFLICT(t, op, uid, pkg, attr, source) DO UPDATE SET
                 end_t=MAX(end_t, excluded.end_t), count=MAX(count, excluded.count)",
                params![
                    r.t,
                    r.end_t,
                    r.op,
                    r.uid,
                    r.pkg,
                    r.attr,
                    r.count,
                    r.state,
                    if r.screen { 1 } else { 0 },
                    r.result,
                    if r.proxied { 1 } else { 0 },
                    r.source
                ],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    #[allow(clippy::too_many_arguments)]
    pub fn insert_call(
        &self,
        t: i64,
        end_t: i64,
        uid: i32,
        pid: i32,
        process: &str,
        iface: &str,
        method: &str,
        count: i64,
        state: &str,
        screen: bool,
        thread: &str,
    ) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO call (t, end_t, uid, pid, process, iface, method, count, state, screen, thread)
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11)
                 ON CONFLICT(t, uid, process, thread, iface, method) DO UPDATE SET
                 end_t=MAX(end_t, excluded.end_t), count=MAX(count, excluded.count)",
                params![
                    t,
                    end_t,
                    uid,
                    pid,
                    process,
                    iface,
                    method,
                    count,
                    state,
                    if screen { 1 } else { 0 },
                    thread
                ],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn insert_connection(&self, r: &ConnectionRow) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO connection (t, end_t, uid, proto, addr, port, count, state, screen, sent, received, sent_unattended)
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12)
                 ON CONFLICT(t, uid, proto, addr, port) DO UPDATE SET
                 end_t=MAX(end_t, excluded.end_t),
                 count=MAX(count, excluded.count),
                 sent=MAX(sent, excluded.sent),
                 received=MAX(received, excluded.received),
                 sent_unattended=MAX(sent_unattended, excluded.sent_unattended)",
                params![
                    r.t,
                    r.end_t,
                    r.uid,
                    r.proto,
                    r.addr,
                    r.port as i32,
                    r.count,
                    r.state,
                    if r.screen { 1 } else { 0 },
                    r.sent,
                    r.received,
                    r.sent_unattended
                ],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn insert_dns(&self, r: &DnsRow) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO dns (t, end_t, uid, domain, qtype, answers, rcode, count)
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8)",
                params![r.t, r.end_t, r.uid, r.domain, r.qtype, r.answers, r.rcode, r.count],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn insert_process_start(
        &self,
        t: i64,
        pid: i32,
        uid: i32,
        process: &str,
        reason: &str,
        component: &str,
    ) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT OR IGNORE INTO process_start (t, pid, uid, process, reason, component)
                 VALUES (?1,?2,?3,?4,?5,?6)",
                params![t, pid, uid, process, reason, component],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    #[allow(clippy::too_many_arguments)]
    pub fn insert_op_history(
        &self,
        span_from: i64,
        span_to: i64,
        uid: i32,
        pkg: &str,
        op: &str,
        fg: i64,
        bg: i64,
        fg_rejected: i64,
        bg_rejected: i64,
        duration: i64,
    ) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT OR REPLACE INTO op_history (span_from, span_to, uid, pkg, op, fg, bg, fg_rejected, bg_rejected, duration)
                 VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10)",
                params![span_from, span_to, uid, pkg, op, fg, bg, fg_rejected, bg_rejected, duration],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn start_session(&self, start_t: i64) -> Result<i64, String> {
        self.conn
            .execute("INSERT INTO session (start_t) VALUES (?1)", params![start_t])
            .map_err(|e| e.to_string())?;
        Ok(self.conn.last_insert_rowid())
    }

    pub fn end_session(&self, id: i64, end_t: i64) -> Result<(), String> {
        self.conn
            .execute(
                "UPDATE session SET end_t=?1 WHERE id=?2",
                params![end_t, id],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn record_monitor_event(&self, t: i64, state: &str, reason: &str) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT OR IGNORE INTO monitor_event (t, state, reason) VALUES (?1,?2,?3)",
                params![t, state, reason],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn record_user_action(&self, t: i64, uid: i32, pkg: &str, action: &str) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO user_action (t, uid, pkg, action) VALUES (?1,?2,?3,?4)",
                params![t, uid, pkg, action],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn record_package_event(&self, t: i64, uid: i32, pkg: &str, event: &str) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO package_event (t, uid, pkg, event) VALUES (?1,?2,?3,?4)",
                params![t, uid, pkg, event],
            )
            .map_err(|e| e.to_string())?;
        Ok(())
    }

    pub fn latest_session_start(&self) -> Result<Option<i64>, String> {
        self.conn
            .query_row(
                "SELECT start_t FROM session ORDER BY id DESC LIMIT 1",
                [],
                |row| row.get(0),
            )
            .optional()
            .map_err(|e| e.to_string())
    }

    /// Rolling retention pruning (default 30 days). `user_action` and `package_event` are kept indefinitely.
    pub fn prune_older_than(&self, now_ms: i64, kept_days: i64) -> Result<usize, String> {
        let cutoff = now_ms - kept_days.max(1) * DAY_MS;
        let mut deleted = 0usize;
        for sql in [
            "DELETE FROM access WHERE end_t < ?1",
            "DELETE FROM call WHERE end_t < ?1",
            "DELETE FROM connection WHERE end_t < ?1",
            "DELETE FROM dns WHERE end_t < ?1",
            "DELETE FROM process_start WHERE t < ?1",
            "DELETE FROM op_history WHERE span_to < ?1",
            "DELETE FROM monitor_event WHERE t < ?1",
        ] {
            deleted += self
                .conn
                .execute(sql, params![cutoff])
                .map_err(|e| e.to_string())?;
        }
        Ok(deleted)
    }

    pub fn total_rows(&self) -> Result<i64, String> {
        let tables = [
            "access",
            "call",
            "connection",
            "dns",
            "process_start",
            "op_history",
            "session",
            "monitor_event",
            "user_action",
            "package_event",
        ];
        let mut total = 0i64;
        for t in tables {
            let c: i64 = self
                .conn
                .query_row(&format!("SELECT COUNT(*) FROM {t}"), [], |r| r.get(0))
                .map_err(|e| e.to_string())?;
            total += c;
        }
        Ok(total)
    }
}
