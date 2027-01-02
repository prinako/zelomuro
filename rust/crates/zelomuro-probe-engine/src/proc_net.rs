// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::net::Ipv6Addr;

const OWNED_TCP_STATES: [u8; 7] = [0x01, 0x02, 0x04, 0x05, 0x08, 0x09, 0x0B];

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SocketEntry {
    pub proto: String,
    pub inode: u64,
    pub uid: i32,
    pub addr: String,
    pub port: u16,
    pub local_port: u16,
}

/// Zero-allocation parser for `/proc/net/{tcp,tcp6,udp,udp6}`.
/// Skips listening/closed sockets and loopback/unspecified/link-local peers.
pub fn parse_proc_net(table: &str, proto: &str) -> Vec<SocketEntry> {
    let is_tcp = proto == "tcp";
    let mut out = Vec::new();
    let mut lines = table.lines();
    // Skip header row
    if lines.next().is_none() {
        return out;
    }
    for line in lines {
        if let Some(entry) = parse_line(line.as_bytes(), proto, is_tcp) {
            out.push(entry);
        }
    }
    out
}

fn parse_line(line: &[u8], proto: &str, is_tcp: bool) -> Option<SocketEntry> {
    let mut it = line
        .split(|&b| b <= b' ')
        .filter(|tok| !tok.is_empty());

    let _sl = it.next()?;
    let local = it.next()?;
    let remote = it.next()?;
    let st_tok = it.next()?;
    let state = parse_hex_u32(st_tok)? as u8;
    if is_tcp {
        if !OWNED_TCP_STATES.contains(&state) {
            return None;
        }
    } else if state != 1 {
        return None;
    }
    let _tx_rx = it.next()?;
    let _tr_tm = it.next()?;
    let _retrnsmt = it.next()?;
    let uid_tok = it.next()?;
    let _timeout = it.next()?;
    let inode_tok = it.next()?;

    let inode = parse_dec_u64(inode_tok)?;
    if inode == 0 {
        return None;
    }
    let uid = parse_dec_i32(uid_tok)?;
    if uid < 0 {
        return None;
    }

    let local_colon = local.iter().rposition(|&b| b == b':')?;
    let local_port = parse_hex_u32(&local[local_colon + 1..])? as u16;
    let remote_colon = remote.iter().position(|&b| b == b':')?;
    let port = parse_hex_u32(&remote[remote_colon + 1..])? as u16;
    if port == 0 {
        return None;
    }
    let addr = decode_kernel_addr(&remote[..remote_colon])?;
    if is_local(&addr) {
        return None;
    }

    Some(SocketEntry {
        proto: proto.to_string(),
        inode,
        uid,
        addr,
        port,
        local_port,
    })
}

fn hex_val(b: u8) -> Option<u8> {
    match b {
        b'0'..=b'9' => Some(b - b'0'),
        b'a'..=b'f' => Some(b - b'a' + 10),
        b'A'..=b'F' => Some(b - b'A' + 10),
        _ => None,
    }
}

fn parse_hex_u32(tok: &[u8]) -> Option<u32> {
    if tok.is_empty() || tok.len() > 8 {
        return None;
    }
    let mut v = 0u32;
    for &b in tok {
        v = (v << 4) | (hex_val(b)? as u32);
    }
    Some(v)
}

fn parse_dec_i32(tok: &[u8]) -> Option<i32> {
    if tok.is_empty() {
        return None;
    }
    let mut v = 0i32;
    for &b in tok {
        if !b.is_ascii_digit() {
            return None;
        }
        v = v.checked_mul(10)?.checked_add((b - b'0') as i32)?;
    }
    Some(v)
}

fn parse_dec_u64(tok: &[u8]) -> Option<u64> {
    if tok.is_empty() {
        return None;
    }
    let mut v = 0u64;
    for &b in tok {
        if !b.is_ascii_digit() {
            return None;
        }
        v = v.checked_mul(10)?.checked_add((b - b'0') as u64)?;
    }
    Some(v)
}

/// Kernel prints each 32-bit word in host byte order (little-endian on ARM/x86 Android).
/// IPv4-mapped IPv6 addresses (`::ffff:a.b.c.d`) are normalized to IPv4.
pub fn decode_kernel_addr(hex: &[u8]) -> Option<String> {
    if hex.len() != 8 && hex.len() != 32 {
        return None;
    }
    let words = hex.len() / 8;
    let mut bytes = [0u8; 16];
    for w in 0..words {
        for i in 0..4 {
            let pos = w * 8 + (3 - i) * 2;
            let hi = hex_val(hex[pos])?;
            let lo = hex_val(hex[pos + 1])?;
            bytes[w * 4 + i] = (hi << 4) | lo;
        }
    }
    if words == 1 {
        return Some(format!("{}.{}.{}.{}", bytes[0], bytes[1], bytes[2], bytes[3]));
    }
    let mapped = bytes[..10].iter().all(|&b| b == 0) && bytes[10] == 0xFF && bytes[11] == 0xFF;
    if mapped {
        return Some(format!(
            "{}.{}.{}.{}",
            bytes[12], bytes[13], bytes[14], bytes[15]
        ));
    }
    Some(Ipv6Addr::from(bytes).to_string())
}

fn is_local(addr: &str) -> bool {
    addr == "0.0.0.0"
        || addr.starts_with("127.")
        || addr == "::"
        || addr == "::1"
        || addr.starts_with("fe80:")
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ConnectionRecord {
    pub t: i64,
    pub end_t: i64,
    pub uid: i32,
    pub proto: String,
    pub addr: String,
    pub port: u16,
    pub count: u32,
    pub state: String,
    pub screen: bool,
    pub sent: i64,
    pub received: i64,
    pub sent_unattended: i64,
}

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
struct AggKey {
    uid: i32,
    proto: String,
    addr: String,
    port: u16,
}

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
struct PortKey {
    uid: i32,
    proto: String,
    local_port: u16,
    remote_port: u16,
}

struct OpenConn {
    record: ConnectionRecord,
    last_seen_ms: i64,
    last_flush_ms: i64,
}

/// Folds repeated `/proc/net` snapshots per `(uid, proto, addr, port)` with:
/// 60s idle close, 10m max span, 15s progress flush, and 120s local-port memory.
pub struct ConnectionAggregator {
    open: HashMap<AggKey, OpenConn>,
    port_memory: HashMap<PortKey, (AggKey, i64)>,
    idle_ms: i64,
    max_span_ms: i64,
    flush_ms: i64,
    port_mem_ms: i64,
}

impl Default for ConnectionAggregator {
    fn default() -> Self {
        Self {
            open: HashMap::new(),
            port_memory: HashMap::new(),
            idle_ms: 60_000,
            max_span_ms: 600_000,
            flush_ms: 15_000,
            port_mem_ms: 120_000,
        }
    }
}

impl ConnectionAggregator {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn ingest_snapshot(
        &mut self,
        now_ms: i64,
        sockets: &[SocketEntry],
        state_fn: impl Fn(i32) -> (String, bool),
    ) -> Vec<ConnectionRecord> {
        let mut flushed = Vec::new();
        for s in sockets {
            let key = AggKey {
                uid: s.uid,
                proto: s.proto.clone(),
                addr: s.addr.clone(),
                port: s.port,
            };
            let pkey = PortKey {
                uid: s.uid,
                proto: s.proto.clone(),
                local_port: s.local_port,
                remote_port: s.port,
            };
            self.port_memory.insert(pkey, (key.clone(), now_ms));

            if let Some(conn) = self.open.get_mut(&key) {
                if now_ms - conn.record.t >= self.max_span_ms {
                    flushed.push(conn.record.clone());
                    let (state, screen) = state_fn(s.uid);
                    conn.record = ConnectionRecord {
                        t: now_ms,
                        end_t: now_ms,
                        uid: s.uid,
                        proto: s.proto.clone(),
                        addr: s.addr.clone(),
                        port: s.port,
                        count: 1,
                        state,
                        screen,
                        sent: 0,
                        received: 0,
                        sent_unattended: 0,
                    };
                    conn.last_flush_ms = now_ms;
                } else {
                    conn.record.end_t = conn.record.end_t.max(now_ms);
                    conn.record.count += 1;
                    if now_ms - conn.last_flush_ms >= self.flush_ms {
                        flushed.push(conn.record.clone());
                        conn.last_flush_ms = now_ms;
                    }
                }
                conn.last_seen_ms = now_ms;
            } else {
                let (state, screen) = state_fn(s.uid);
                let rec = ConnectionRecord {
                    t: now_ms,
                    end_t: now_ms,
                    uid: s.uid,
                    proto: s.proto.clone(),
                    addr: s.addr.clone(),
                    port: s.port,
                    count: 1,
                    state,
                    screen,
                    sent: 0,
                    received: 0,
                    sent_unattended: 0,
                };
                self.open.insert(
                    key,
                    OpenConn {
                        record: rec,
                        last_seen_ms: now_ms,
                        last_flush_ms: now_ms,
                    },
                );
            }
        }

        self.open.retain(|_, conn| {
            if now_ms - conn.last_seen_ms >= self.idle_ms {
                flushed.push(conn.record.clone());
                false
            } else {
                true
            }
        });
        self.port_memory
            .retain(|_, (_, seen)| now_ms - *seen <= self.port_mem_ms);

        flushed
    }

    pub fn attribute_flow_bytes(
        &mut self,
        uid: i32,
        proto: &str,
        local_port: u16,
        remote_port: u16,
        sent: i64,
        received: i64,
        sent_unattended: i64,
    ) -> bool {
        let pkey = PortKey {
            uid,
            proto: proto.to_string(),
            local_port,
            remote_port,
        };
        let Some((agg_key, _)) = self.port_memory.get(&pkey).cloned() else {
            return false;
        };
        if let Some(conn) = self.open.get_mut(&agg_key) {
            conn.record.sent += sent;
            conn.record.received += received;
            conn.record.sent_unattended += sent_unattended;
            true
        } else {
            false
        }
    }

    pub fn flush_all(&mut self) -> Vec<ConnectionRecord> {
        self.open.drain().map(|(_, c)| c.record).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_tcp_and_ipv6_mapped_entries() {
        let table = "\
  sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
   0: 0100007F:0BB8 00000000:0000 0A 00000000:00000000 00:00000000 00000000  1000        0 100
   1: 0200000A:C350 22D8B85D:01BB 01 00000000:00000000 00:00000000 00000000 10150        0 200
   2: 0200000A:C351 0100007F:01BB 01 00000000:00000000 00:00000000 00000000 10150        0 201
";
        let entries = parse_proc_net(table, "tcp");
        assert_eq!(entries.len(), 1);
        assert_eq!(entries[0].uid, 10150);
        assert_eq!(entries[0].addr, "93.184.216.34");
        assert_eq!(entries[0].port, 443);
        assert_eq!(entries[0].local_port, 50000);
        assert_eq!(entries[0].inode, 200);

        // IPv4-mapped IPv6 address for 8.8.8.8
        let mapped = decode_kernel_addr(b"0000000000000000FFFF000008080808").unwrap();
        assert_eq!(mapped, "8.8.8.8");
    }

    #[test]
    fn aggregates_connections_and_attributes_bytes() {
        let mut agg = ConnectionAggregator::new();
        let sock = SocketEntry {
            proto: "tcp".into(),
            inode: 42,
            uid: 10123,
            addr: "1.1.1.1".into(),
            port: 443,
            local_port: 40001,
        };
        assert!(agg
            .ingest_snapshot(1_000, &[sock.clone()], |_| ("bg".into(), false))
            .is_empty());
        assert!(agg.attribute_flow_bytes(10123, "tcp", 40001, 443, 5000, 1200, 5000));
        let flushed = agg.ingest_snapshot(62_000, &[], |_| ("bg".into(), false));
        assert_eq!(flushed.len(), 1);
        assert_eq!(flushed[0].sent, 5000);
        assert_eq!(flushed[0].sent_unattended, 5000);
    }
}
