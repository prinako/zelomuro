// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

const MAX_DISPATCH_NS: i64 = 100_000_000;

/// Minimal zero-copy protobuf wire cursor matching Perfetto's Trace format.
pub struct ProtoCursor<'a> {
    data: &'a [u8],
    pos: usize,
    end: usize,
    pub field: u32,
    pub wire: u8,
    pub value: u64,
    pub slice_start: usize,
    pub slice_end: usize,
}

impl<'a> ProtoCursor<'a> {
    pub fn new(data: &'a [u8], start: usize, end: usize) -> Self {
        let clamped_end = end.min(data.len());
        let clamped_start = start.min(clamped_end);
        Self {
            data,
            pos: clamped_start,
            end: clamped_end,
            field: 0,
            wire: 0,
            value: 0,
            slice_start: 0,
            slice_end: 0,
        }
    }

    pub fn is_message(&self) -> bool {
        self.wire == 2
    }

    pub fn child(&self) -> ProtoCursor<'a> {
        ProtoCursor::new(self.data, self.slice_start, self.slice_end)
    }

    pub fn bytes(&self) -> &'a [u8] {
        &self.data[self.slice_start..self.slice_end]
    }

    pub fn text(&self, max_len: usize) -> &'a str {
        let len = (self.slice_end - self.slice_start).min(max_len);
        std::str::from_utf8(&self.data[self.slice_start..self.slice_start + len]).unwrap_or("")
    }

    pub fn sum_packed_varints(&self) -> u64 {
        let mut p = self.slice_start;
        let mut sum = 0u64;
        while p < self.slice_end {
            if let Some((v, next)) = read_varint(self.data, p, self.slice_end) {
                sum = sum.saturating_add(v);
                p = next;
            } else {
                break;
            }
        }
        sum
    }

    pub fn next_field(&mut self) -> bool {
        if self.pos >= self.end {
            return false;
        }
        let Some((tag, next)) = read_varint(self.data, self.pos, self.end) else {
            self.pos = self.end;
            return false;
        };
        self.pos = next;
        self.field = (tag >> 3) as u32;
        self.wire = (tag & 0x07) as u8;
        match self.wire {
            0 => {
                let Some((v, n)) = read_varint(self.data, self.pos, self.end) else {
                    self.pos = self.end;
                    return false;
                };
                self.value = v;
                self.pos = n;
            }
            1 => {
                if self.pos + 8 > self.end {
                    self.pos = self.end;
                    return false;
                }
                let mut b = [0u8; 8];
                b.copy_from_slice(&self.data[self.pos..self.pos + 8]);
                self.value = u64::from_le_bytes(b);
                self.pos += 8;
            }
            2 => {
                let Some((len, n)) = read_varint(self.data, self.pos, self.end) else {
                    self.pos = self.end;
                    return false;
                };
                let len = len as usize;
                if n.saturating_add(len) > self.end {
                    self.pos = self.end;
                    return false;
                }
                self.slice_start = n;
                self.slice_end = n + len;
                self.pos = n + len;
            }
            5 => {
                if self.pos + 4 > self.end {
                    self.pos = self.end;
                    return false;
                }
                let mut b = [0u8; 4];
                b.copy_from_slice(&self.data[self.pos..self.pos + 4]);
                self.value = u32::from_le_bytes(b) as u64;
                self.pos += 4;
            }
            _ => {
                self.pos = self.end;
                return false;
            }
        }
        true
    }
}

fn read_varint(data: &[u8], mut pos: usize, end: usize) -> Option<(u64, usize)> {
    let mut result = 0u64;
    let mut shift = 0u32;
    while pos < end && shift < 64 {
        let byte = data[pos];
        pos += 1;
        result |= ((byte & 0x7F) as u64) << shift;
        if (byte & 0x80) == 0 {
            return Some((result, pos));
        }
        shift += 7;
    }
    None
}

/// Iterates every `FtraceEvent` inside `Trace.packet(1).ftrace_events(3).event(3)`.
fn for_each_ftrace_event<'a>(trace: &'a [u8], mut f: impl FnMut(ProtoCursor<'a>)) {
    let mut packets = ProtoCursor::new(trace, 0, trace.len());
    while packets.next_field() {
        if packets.field != 1 || !packets.is_message() {
            continue;
        }
        let mut pkt = packets.child();
        while pkt.next_field() {
            if pkt.field != 3 || !pkt.is_message() {
                continue;
            }
            let mut bundle = pkt.child();
            while bundle.next_field() {
                if bundle.field == 3 && bundle.is_message() {
                    f(bundle.child());
                }
            }
        }
    }
}

/// Fast byte-level matcher for:
/// `B|<pid>|AIDL::<lang>::<Interface>::<method>::server`
/// `B|<pid>|AIDL::<lang>::<Interface>::<method>::cppServer`
/// and Android 11 form: `B|<pid>|<Interface>::<method>::cppServer`
fn parse_aidl_slice(text: &str) -> Option<(String, String)> {
    let trimmed = text.trim_end();
    if !trimmed.starts_with("B|") {
        return None;
    }
    let rest = &trimmed[2..];
    let pipe = rest.find('|')?;
    let mut body = &rest[pipe + 1..];
    if let Some(after_aidl) = body.strip_prefix("AIDL::") {
        let lang_end = after_aidl.find("::")?;
        body = &after_aidl[lang_end + 2..];
    }
    let body = body
        .strip_suffix("::server")
        .or_else(|| body.strip_suffix("::cppServer"))?;
    let sep = body.rfind("::")?;
    let iface_full = &body[..sep];
    let method = &body[sep + 2..];
    if iface_full.is_empty() || method.is_empty() {
        return None;
    }
    let iface = iface_full.rsplit('.').next().unwrap_or(iface_full);
    Some((iface.to_string(), method.to_string()))
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BinderCall {
    pub timestamp_ns: i64,
    pub client_tid: i32,
    pub iface: String,
    pub method: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BinderCallsResult {
    pub calls: Vec<BinderCall>,
    pub watermark_ns: i64,
}

struct Tx {
    timestamp_ns: i64,
    client_tid: i32,
    to_proc: i32,
    code: i32,
}

struct Recv {
    timestamp_ns: i64,
    debug_id: i64,
}

struct Slice {
    timestamp_ns: i64,
    tid: i32,
    iface: String,
    method: String,
}

/// Correlates server-side AIDL slices and unmatched ContentProvider binder transactions
/// with their calling thread ID.
pub fn parse_binder_calls(
    trace: &[u8],
    watermark_ns: i64,
    provider_op: impl Fn(i32, i32) -> Option<(String, String)>,
    selected: impl Fn(&str, &str) -> bool,
) -> BinderCallsResult {
    let mut transactions: HashMap<i64, Tx> = HashMap::new();
    let mut received: HashMap<i32, Vec<Recv>> = HashMap::new();
    let mut slices: Vec<Slice> = Vec::new();
    let mut latest = watermark_ns;

    for_each_ftrace_event(trace, |mut ev| {
        let mut ts = 0i64;
        let mut tid = 0i32;
        while ev.next_field() {
            match ev.field {
                1 => ts = ev.value as i64,
                2 => tid = ev.value as i32,
                50 if ev.is_message() => {
                    let mut c = ev.child();
                    let mut debug_id = -1i64;
                    let mut reply = 0u64;
                    let mut to_proc = 0i32;
                    let mut code = 0i32;
                    while c.next_field() {
                        match c.field {
                            1 => debug_id = c.value as i64,
                            3 => to_proc = c.value as i32,
                            5 => reply = c.value,
                            6 => code = c.value as i32,
                            _ => {}
                        }
                    }
                    if debug_id >= 0 && reply == 0 {
                        transactions.insert(
                            debug_id,
                            Tx {
                                timestamp_ns: ts,
                                client_tid: tid,
                                to_proc,
                                code,
                            },
                        );
                    }
                }
                51 if ev.is_message() => {
                    let mut c = ev.child();
                    while c.next_field() {
                        if c.field == 1 {
                            received.entry(tid).or_default().push(Recv {
                                timestamp_ns: ts,
                                debug_id: c.value as i64,
                            });
                        }
                    }
                }
                3 if ev.is_message() => {
                    let mut c = ev.child();
                    while c.next_field() {
                        if c.field == 2 && c.is_message() {
                            if let Some((iface, method)) = parse_aidl_slice(c.text(256)) {
                                slices.push(Slice {
                                    timestamp_ns: ts,
                                    tid,
                                    iface,
                                    method,
                                });
                            }
                        }
                    }
                }
                _ => {}
            }
        }
        if ts > latest {
            latest = ts;
        }
    });

    for list in received.values_mut() {
        list.sort_by_key(|r| r.timestamp_ns);
    }
    slices.sort_by_key(|s| s.timestamp_ns);

    let mut claimed: HashSet<i64> = HashSet::new();
    let mut calls: Vec<BinderCall> = Vec::new();

    for s in slices {
        let Some(on_thread) = received.get(&s.tid) else {
            continue;
        };
        let pos = on_thread.partition_point(|r| r.timestamp_ns <= s.timestamp_ns);
        if pos == 0 {
            continue;
        }
        let r = &on_thread[pos - 1];
        if s.timestamp_ns - r.timestamp_ns > MAX_DISPATCH_NS {
            continue;
        }
        if !claimed.insert(r.debug_id) {
            continue;
        }
        if s.timestamp_ns <= watermark_ns || !selected(&s.iface, &s.method) {
            continue;
        }
        if let Some(t) = transactions.get(&r.debug_id) {
            calls.push(BinderCall {
                timestamp_ns: s.timestamp_ns,
                client_tid: t.client_tid,
                iface: s.iface,
                method: s.method,
            });
        }
    }

    for (debug_id, t) in transactions {
        if t.timestamp_ns <= watermark_ns || claimed.contains(&debug_id) {
            continue;
        }
        if let Some((iface, method)) = provider_op(t.to_proc, t.code) {
            if selected(&iface, &method) {
                calls.push(BinderCall {
                    timestamp_ns: t.timestamp_ns,
                    client_tid: t.client_tid,
                    iface,
                    method,
                });
            }
        }
    }

    calls.sort_by_key(|c| c.timestamp_ns);
    BinderCallsResult {
        calls,
        watermark_ns: latest,
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct FlowKey {
    pub uid: i32,
    pub proto: String,
    pub local_port: u16,
    pub remote_port: u16,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct NetworkFlowBytes {
    pub sent: i64,
    pub received: i64,
    pub sent_at: Vec<(i64, i64)>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct NetworkPacketsResult {
    pub flows: Vec<(FlowKey, NetworkFlowBytes)>,
    pub watermark_ns: i64,
}

fn read_packet_event(mut c: ProtoCursor<'_>) -> Option<(FlowKey, bool, i64)> {
    let mut direction = 0u64;
    let mut length = 0i64;
    let mut uid = -1i64;
    let mut proto = 0u64;
    let mut local = 0u64;
    let mut remote = 0u64;
    while c.next_field() {
        match c.field {
            1 => direction = c.value,
            3 => length = c.value as i64,
            4 => uid = c.value as i64,
            6 => proto = c.value,
            8 => local = c.value,
            9 => remote = c.value,
            _ => {}
        }
    }
    let proto_name = match proto {
        6 => "tcp",
        17 => "udp",
        _ => return None,
    };
    if uid < 0 || !(1..=2).contains(&direction) {
        return None;
    }
    Some((
        FlowKey {
            uid: uid as i32,
            proto: proto_name.to_string(),
            local_port: local as u16,
            remote_port: remote as u16,
        },
        direction == 2,
        length,
    ))
}

/// Parses `android.network_packets` (Android 14+) Perfetto TracePackets.
pub fn parse_network_packets(trace: &[u8], watermark_ns: i64) -> NetworkPacketsResult {
    let mut map: HashMap<FlowKey, NetworkFlowBytes> = HashMap::new();
    let mut latest = watermark_ns;

    let mut packets = ProtoCursor::new(trace, 0, trace.len());
    while packets.next_field() {
        if packets.field != 1 || !packets.is_message() {
            continue;
        }
        let mut pkt = packets.child();
        let mut ts = 0i64;
        let mut ev_bounds: Option<(usize, usize)> = None;
        let mut bundle_bounds: Option<(usize, usize)> = None;
        while pkt.next_field() {
            match pkt.field {
                8 => ts = pkt.value as i64,
                88 if pkt.is_message() => ev_bounds = Some((pkt.slice_start, pkt.slice_end)),
                92 if pkt.is_message() => bundle_bounds = Some((pkt.slice_start, pkt.slice_end)),
                _ => {}
            }
        }
        if ts <= watermark_ns || (ev_bounds.is_none() && bundle_bounds.is_none()) {
            continue;
        }
        if ts > latest {
            latest = ts;
        }
        if let Some((s, e)) = ev_bounds {
            if let Some((flow, outgoing, len)) = read_packet_event(ProtoCursor::new(trace, s, e)) {
                let entry = map.entry(flow).or_default();
                if outgoing {
                    entry.sent += len;
                    entry.sent_at.push((ts, len));
                } else {
                    entry.received += len;
                }
            }
        } else if let Some((s, e)) = bundle_bounds {
            let mut b = ProtoCursor::new(trace, s, e);
            let mut ctx: Option<(FlowKey, bool, i64)> = None;
            let mut total: i64 = -1;
            let mut lengths: i64 = 0;
            while b.next_field() {
                match b.field {
                    2 if b.is_message() => ctx = read_packet_event(b.child()),
                    4 => {
                        if b.is_message() {
                            lengths += b.sum_packed_varints() as i64;
                        } else {
                            lengths += b.value as i64;
                        }
                    }
                    7 => total = b.value as i64,
                    _ => {}
                }
            }
            if let Some((flow, outgoing, _)) = ctx {
                let n = if total >= 0 { total } else { lengths };
                let entry = map.entry(flow).or_default();
                if outgoing {
                    entry.sent += n;
                    entry.sent_at.push((ts, n));
                } else {
                    entry.received += n;
                }
            }
        }
    }

    NetworkPacketsResult {
        flows: map.into_iter().collect(),
        watermark_ns: latest,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn encode_varint(buf: &mut Vec<u8>, mut v: u64) {
        loop {
            let mut b = (v & 0x7F) as u8;
            v >>= 7;
            if v != 0 {
                b |= 0x80;
            }
            buf.push(b);
            if v == 0 {
                break;
            }
        }
    }

    fn encode_field_varint(buf: &mut Vec<u8>, field: u32, v: u64) {
        encode_varint(buf, ((field as u64) << 3) | 0);
        encode_varint(buf, v);
    }

    fn encode_field_bytes(buf: &mut Vec<u8>, field: u32, data: &[u8]) {
        encode_varint(buf, ((field as u64) << 3) | 2);
        encode_varint(buf, data.len() as u64);
        buf.extend_from_slice(data);
    }

    #[test]
    fn parses_aidl_slice_formats() {
        assert_eq!(
            parse_aidl_slice("B|1234|AIDL::java::android.location.ILocationManager::getLastLocation::server"),
            Some(("ILocationManager".into(), "getLastLocation".into()))
        );
        assert_eq!(
            parse_aidl_slice("B|1234|ILocationManager::getLastLocation::cppServer"),
            Some(("ILocationManager".into(), "getLastLocation".into()))
        );
        assert!(parse_aidl_slice("E|1234").is_none());
    }

    #[test]
    fn correlates_binder_transaction_with_server_slice() {
        let mut tx = Vec::new();
        encode_field_varint(&mut tx, 1, 77); // debug_id
        encode_field_varint(&mut tx, 3, 200); // to_proc
        encode_field_varint(&mut tx, 5, 0); // not reply

        let mut ev1 = Vec::new();
        encode_field_varint(&mut ev1, 1, 1_000_000);
        encode_field_varint(&mut ev1, 2, 555); // client tid
        encode_field_bytes(&mut ev1, 50, &tx);

        let mut rx = Vec::new();
        encode_field_varint(&mut rx, 1, 77);
        let mut ev2 = Vec::new();
        encode_field_varint(&mut ev2, 1, 1_000_100);
        encode_field_varint(&mut ev2, 2, 888); // server tid
        encode_field_bytes(&mut ev2, 51, &rx);

        let mut print = Vec::new();
        encode_field_bytes(
            &mut print,
            2,
            b"B|888|AIDL::java::android.location.ILocationManager::getLastLocation::server",
        );
        let mut ev3 = Vec::new();
        encode_field_varint(&mut ev3, 1, 1_000_200);
        encode_field_varint(&mut ev3, 2, 888);
        encode_field_bytes(&mut ev3, 3, &print);

        let mut ftrace = Vec::new();
        encode_field_bytes(&mut ftrace, 3, &ev1);
        encode_field_bytes(&mut ftrace, 3, &ev2);
        encode_field_bytes(&mut ftrace, 3, &ev3);

        let mut pkt = Vec::new();
        encode_field_bytes(&mut pkt, 3, &ftrace);
        let mut trace = Vec::new();
        encode_field_bytes(&mut trace, 1, &pkt);

        let res = parse_binder_calls(&trace, 0, |_, _| None, |_, _| true);
        assert_eq!(res.calls.len(), 1);
        assert_eq!(res.calls[0].client_tid, 555);
        assert_eq!(res.calls[0].iface, "ILocationManager");
        assert_eq!(res.calls[0].method, "getLastLocation");
    }

    #[test]
    fn parses_network_packet_events() {
        let mut np = Vec::new();
        encode_field_varint(&mut np, 1, 2); // outgoing
        encode_field_varint(&mut np, 3, 1400);
        encode_field_varint(&mut np, 4, 10150);
        encode_field_varint(&mut np, 6, 6); // tcp
        encode_field_varint(&mut np, 8, 50000);
        encode_field_varint(&mut np, 9, 443);

        let mut pkt = Vec::new();
        encode_field_varint(&mut pkt, 8, 9_000_000);
        encode_field_bytes(&mut pkt, 88, &np);

        let mut trace = Vec::new();
        encode_field_bytes(&mut trace, 1, &pkt);

        let res = parse_network_packets(&trace, 0);
        assert_eq!(res.flows.len(), 1);
        assert_eq!(res.flows[0].0.uid, 10150);
        assert_eq!(res.flows[0].1.sent, 1400);
    }
}
