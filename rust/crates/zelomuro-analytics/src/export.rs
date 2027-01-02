// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::io::{self, Write};
use zip::write::SimpleFileOptions;
use zip::{CompressionMethod, ZipWriter};

use crate::store::AnalyticsStore;

const UTF8_BOM: &[u8] = b"\xEF\xBB\xBF";

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExportRequest {
    pub from_ms: i64,
    pub to_ms: i64,
    pub filter_uid: Option<i32>,
    pub profile_json: Option<String>,
}

/// Streams a privacy-preserving local ZIP export containing README.txt, summary.md,
/// sessions.csv, and raw/*.csv (UTF-8 with BOM for spreadsheet compatibility).
pub fn export_zip<W: Write + io::Seek>(
    store: &AnalyticsStore,
    req: &ExportRequest,
    writer: W,
) -> Result<usize, String> {
    let mut zip = ZipWriter::new(writer);
    let opts = SimpleFileOptions::default().compression_method(CompressionMethod::Deflated);
    let mut total_rows = 0usize;

    zip.start_file("README.txt", opts).map_err(|e| e.to_string())?;
    zip.write_all(
        b"Zelomuro Local Activity Export\nGenerated entirely on-device. No data left your phone.\n",
    )
    .map_err(|e| e.to_string())?;

    // raw/accesses.csv
    zip.start_file("raw/accesses.csv", opts)
        .map_err(|e| e.to_string())?;
    zip.write_all(UTF8_BOM).map_err(|e| e.to_string())?;
    {
        let mut wtr = csv::Writer::from_writer(&mut zip);
        wtr.write_record(["t", "end_t", "op", "uid", "pkg", "attr", "count", "state", "screen", "result", "source"])
            .map_err(|e| e.to_string())?;
        let mut stmt = store
            .conn
            .prepare(
                "SELECT t, end_t, op, uid, COALESCE(pkg,''), COALESCE(attr,''), count, state, screen, result, source
                 FROM access WHERE end_t >= ?1 AND t <= ?2 AND (?3 IS NULL OR uid = ?3) ORDER BY t ASC",
            )
            .map_err(|e| e.to_string())?;
        let rows = stmt
            .query_map(rusqlite::params![req.from_ms, req.to_ms, req.filter_uid], |r| {
                Ok((
                    r.get::<_, i64>(0)?,
                    r.get::<_, i64>(1)?,
                    r.get::<_, String>(2)?,
                    r.get::<_, i32>(3)?,
                    r.get::<_, String>(4)?,
                    r.get::<_, String>(5)?,
                    r.get::<_, i64>(6)?,
                    r.get::<_, String>(7)?,
                    r.get::<_, i32>(8)?,
                    r.get::<_, String>(9)?,
                    r.get::<_, String>(10)?,
                ))
            })
            .map_err(|e| e.to_string())?;
        for row in rows.map_while(Result::ok) {
            wtr.write_record([
                row.0.to_string(),
                row.1.to_string(),
                row.2,
                row.3.to_string(),
                row.4,
                row.5,
                row.6.to_string(),
                row.7,
                row.8.to_string(),
                row.9,
                row.10,
            ])
            .map_err(|e| e.to_string())?;
            total_rows += 1;
        }
        wtr.flush().map_err(|e| e.to_string())?;
    }

    // raw/connections.csv
    zip.start_file("raw/connections.csv", opts)
        .map_err(|e| e.to_string())?;
    zip.write_all(UTF8_BOM).map_err(|e| e.to_string())?;
    {
        let mut wtr = csv::Writer::from_writer(&mut zip);
        wtr.write_record(["t", "end_t", "uid", "proto", "addr", "port", "count", "state", "screen", "sent", "received", "sent_unattended"])
            .map_err(|e| e.to_string())?;
        let mut stmt = store
            .conn
            .prepare(
                "SELECT t, end_t, uid, proto, addr, port, count, state, screen, sent, received, sent_unattended
                 FROM connection WHERE end_t >= ?1 AND t <= ?2 AND (?3 IS NULL OR uid = ?3) ORDER BY t ASC",
            )
            .map_err(|e| e.to_string())?;
        let rows = stmt
            .query_map(rusqlite::params![req.from_ms, req.to_ms, req.filter_uid], |r| {
                Ok((
                    r.get::<_, i64>(0)?,
                    r.get::<_, i64>(1)?,
                    r.get::<_, i32>(2)?,
                    r.get::<_, String>(3)?,
                    r.get::<_, String>(4)?,
                    r.get::<_, i32>(5)?,
                    r.get::<_, i64>(6)?,
                    r.get::<_, String>(7)?,
                    r.get::<_, i32>(8)?,
                    r.get::<_, i64>(9)?,
                    r.get::<_, i64>(10)?,
                    r.get::<_, i64>(11)?,
                ))
            })
            .map_err(|e| e.to_string())?;
        for row in rows.map_while(Result::ok) {
            wtr.write_record([
                row.0.to_string(),
                row.1.to_string(),
                row.2.to_string(),
                row.3,
                row.4,
                row.5.to_string(),
                row.6.to_string(),
                row.7,
                row.8.to_string(),
                row.9.to_string(),
                row.10.to_string(),
                row.11.to_string(),
            ])
            .map_err(|e| e.to_string())?;
            total_rows += 1;
        }
        wtr.flush().map_err(|e| e.to_string())?;
    }

    // raw/dns.csv
    zip.start_file("raw/dns.csv", opts)
        .map_err(|e| e.to_string())?;
    zip.write_all(UTF8_BOM).map_err(|e| e.to_string())?;
    {
        let mut wtr = csv::Writer::from_writer(&mut zip);
        wtr.write_record(["t", "end_t", "uid", "domain", "qtype", "answers", "rcode", "count"])
            .map_err(|e| e.to_string())?;
        let mut stmt = store
            .conn
            .prepare(
                "SELECT t, end_t, uid, domain, qtype, answers, rcode, count
                 FROM dns WHERE end_t >= ?1 AND t <= ?2 AND (?3 IS NULL OR uid = ?3) ORDER BY t ASC",
            )
            .map_err(|e| e.to_string())?;
        let rows = stmt
            .query_map(rusqlite::params![req.from_ms, req.to_ms, req.filter_uid], |r| {
                Ok((
                    r.get::<_, i64>(0)?,
                    r.get::<_, i64>(1)?,
                    r.get::<_, i32>(2)?,
                    r.get::<_, String>(3)?,
                    r.get::<_, i32>(4)?,
                    r.get::<_, String>(5)?,
                    r.get::<_, i32>(6)?,
                    r.get::<_, i64>(7)?,
                ))
            })
            .map_err(|e| e.to_string())?;
        for row in rows.map_while(Result::ok) {
            wtr.write_record([
                row.0.to_string(),
                row.1.to_string(),
                row.2.to_string(),
                row.3,
                row.4.to_string(),
                row.5,
                row.6.to_string(),
                row.7.to_string(),
            ])
            .map_err(|e| e.to_string())?;
            total_rows += 1;
        }
        wtr.flush().map_err(|e| e.to_string())?;
    }

    // raw/process_starts.csv
    zip.start_file("raw/process_starts.csv", opts)
        .map_err(|e| e.to_string())?;
    zip.write_all(UTF8_BOM).map_err(|e| e.to_string())?;
    {
        let mut wtr = csv::Writer::from_writer(&mut zip);
        wtr.write_record(["t", "pid", "uid", "process", "reason", "component"])
            .map_err(|e| e.to_string())?;
        let mut stmt = store
            .conn
            .prepare(
                "SELECT t, pid, uid, process, reason, component
                 FROM process_start WHERE t >= ?1 AND t <= ?2 AND (?3 IS NULL OR uid = ?3) ORDER BY t ASC",
            )
            .map_err(|e| e.to_string())?;
        let rows = stmt
            .query_map(rusqlite::params![req.from_ms, req.to_ms, req.filter_uid], |r| {
                Ok((
                    r.get::<_, i64>(0)?,
                    r.get::<_, i32>(1)?,
                    r.get::<_, i32>(2)?,
                    r.get::<_, String>(3)?,
                    r.get::<_, String>(4)?,
                    r.get::<_, String>(5)?,
                ))
            })
            .map_err(|e| e.to_string())?;
        for row in rows.map_while(Result::ok) {
            wtr.write_record([
                row.0.to_string(),
                row.1.to_string(),
                row.2.to_string(),
                row.3,
                row.4,
                row.5,
            ])
            .map_err(|e| e.to_string())?;
            total_rows += 1;
        }
        wtr.flush().map_err(|e| e.to_string())?;
    }

    // summary.md
    zip.start_file("summary.md", opts)
        .map_err(|e| e.to_string())?;
    let summary = format!(
        "# Zelomuro Export Summary\n\n- Range: {} .. {}\n- Filter UID: {:?}\n- Exported rows: {}\n",
        req.from_ms, req.to_ms, req.filter_uid, total_rows
    );
    zip.write_all(summary.as_bytes()).map_err(|e| e.to_string())?;

    if let Some(ref profile) = req.profile_json {
        zip.start_file("app/profile.json", opts)
            .map_err(|e| e.to_string())?;
        zip.write_all(profile.as_bytes()).map_err(|e| e.to_string())?;
    }

    zip.finish().map_err(|e| e.to_string())?;
    Ok(total_rows)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::store::{AccessRow, EncryptedBlobCodec};
    use std::io::Cursor;

    #[test]
    fn encrypted_snapshot_and_zip_export_round_trip() {
        let store = AnalyticsStore::open_in_memory().unwrap();
        store
            .insert_access(&AccessRow {
                t: 1000,
                end_t: 2000,
                op: "FINE_LOCATION".into(),
                uid: 10050,
                pkg: "com.test".into(),
                attr: "".into(),
                count: 3,
                state: "bg".into(),
                screen: false,
                result: "allowed".into(),
                proxied: false,
                source: "live".into(),
            })
            .unwrap();

        let key = [7u8; 32];
        let tmp = std::env::temp_dir().join(format!("zelomuro_db_test_{}.enc", std::process::id()));
        store.save_encrypted(&tmp, key).unwrap();
        let reopened = AnalyticsStore::load_encrypted(&tmp, key).unwrap();
        assert_eq!(reopened.total_rows().unwrap(), 1);
        assert!(AnalyticsStore::load_encrypted(&tmp, [8u8; 32]).is_err());
        AnalyticsStore::wipe_file(&tmp).unwrap();

        let mut buf = Cursor::new(Vec::<u8>::new());
        let rows = export_zip(
            &store,
            &ExportRequest {
                from_ms: 0,
                to_ms: 5000,
                filter_uid: None,
                profile_json: Some("{\"pkg\":\"com.test\"}".into()),
            },
            &mut buf,
        )
        .unwrap();
        assert_eq!(rows, 1);
        assert!(buf.into_inner().len() > 100);

        let codec = EncryptedBlobCodec::new(key);
        let enc = codec.encrypt(b"aad", b"secret").unwrap();
        assert_eq!(codec.decrypt(b"aad", &enc).unwrap(), b"secret");
    }
}
