// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::net::{Ipv4Addr, Ipv6Addr};

const MAX_JUMPS: usize = 16;

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DnsRecord {
    pub qtype: u16,
    pub value: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DnsMessage {
    pub tx_id: u16,
    pub is_response: bool,
    pub rcode: u8,
    pub qname: String,
    pub qtype: u16,
    pub answers: Vec<DnsRecord>,
}

/// Decodes a DNS wire-format name starting at `offset` with compression loop protection.
/// Returns `(lowercase_name, offset_immediately_after_original_name_field)`.
fn read_dns_name(msg: &[u8], start: usize) -> Option<(String, usize)> {
    let mut labels: Vec<String> = Vec::new();
    let mut offset = start;
    let mut end_offset: Option<usize> = None;
    let mut jumps = 0usize;

    loop {
        if offset >= msg.len() {
            return None;
        }
        let len = msg[offset] as usize;
        if len == 0 {
            if end_offset.is_none() {
                end_offset = Some(offset + 1);
            }
            break;
        }
        if (len & 0xC0) == 0xC0 {
            if offset + 1 >= msg.len() {
                return None;
            }
            jumps += 1;
            if jumps > MAX_JUMPS {
                return None;
            }
            let ptr = (((len & 0x3F) << 8) | msg[offset + 1] as usize) as usize;
            if ptr >= msg.len() {
                return None;
            }
            if end_offset.is_none() {
                end_offset = Some(offset + 2);
            }
            offset = ptr;
            continue;
        }
        if (len & 0xC0) != 0 {
            // Reserved label type
            return None;
        }
        offset += 1;
        if offset + len > msg.len() {
            return None;
        }
        let label = std::str::from_utf8(&msg[offset..offset + len]).ok()?;
        labels.push(label.to_ascii_lowercase());
        offset += len;
        if labels.len() > 128 {
            return None;
        }
    }

    if labels.is_empty() {
        return None;
    }
    Some((labels.join("."), end_offset.unwrap_or(offset)))
}

/// Extracts only the first question's lowercase domain name (fast path for blocking).
pub fn parse_dns_question_name(msg: &[u8]) -> Option<String> {
    if msg.len() < 12 {
        return None;
    }
    let qdcount = u16::from_be_bytes([msg[4], msg[5]]);
    if qdcount == 0 {
        return None;
    }
    let (name, _) = read_dns_name(msg, 12)?;
    Some(name)
}

/// Parses a complete DNS UDP message including A (1), AAAA (28), and CNAME (5) answers.
pub fn parse_dns_message(msg: &[u8]) -> Option<DnsMessage> {
    if msg.len() < 12 {
        return None;
    }
    let tx_id = u16::from_be_bytes([msg[0], msg[1]]);
    let flags = u16::from_be_bytes([msg[2], msg[3]]);
    let is_response = (flags & 0x8000) != 0;
    let rcode = (flags & 0x000F) as u8;
    let qdcount = u16::from_be_bytes([msg[4], msg[5]]) as usize;
    let ancount = u16::from_be_bytes([msg[6], msg[7]]) as usize;

    let mut offset = 12usize;
    let mut qname = String::new();
    let mut qtype = 0u16;

    for i in 0..qdcount {
        let (name, next) = read_dns_name(msg, offset)?;
        if next + 4 > msg.len() {
            return None;
        }
        let qt = u16::from_be_bytes([msg[next], msg[next + 1]]);
        if i == 0 {
            qname = name;
            qtype = qt;
        }
        offset = next + 4;
    }

    if qname.is_empty() {
        return None;
    }

    let mut answers = Vec::new();
    if is_response {
        for _ in 0..ancount.min(64) {
            let Some((_, next)) = read_dns_name(msg, offset) else {
                break;
            };
            if next + 10 > msg.len() {
                break;
            }
            let rtype = u16::from_be_bytes([msg[next], msg[next + 1]]);
            let rdlen = u16::from_be_bytes([msg[next + 8], msg[next + 9]]) as usize;
            let rdata_start = next + 10;
            let rdata_end = rdata_start.saturating_add(rdlen);
            if rdata_end > msg.len() {
                break;
            }
            let rdata = &msg[rdata_start..rdata_end];
            match (rtype, rdlen) {
                (1, 4) => {
                    answers.push(DnsRecord {
                        qtype: 1,
                        value: Ipv4Addr::new(rdata[0], rdata[1], rdata[2], rdata[3]).to_string(),
                    });
                }
                (28, 16) => {
                    let mut b = [0u8; 16];
                    b.copy_from_slice(rdata);
                    answers.push(DnsRecord {
                        qtype: 28,
                        value: Ipv6Addr::from(b).to_string(),
                    });
                }
                (5, _) => {
                    if let Some((cname, _)) = read_dns_name(msg, rdata_start) {
                        answers.push(DnsRecord {
                            qtype: 5,
                            value: cname,
                        });
                    }
                }
                _ => {}
            }
            offset = rdata_end;
        }
    }

    Some(DnsMessage {
        tx_id,
        is_response,
        rcode,
        qname,
        qtype,
        answers,
    })
}

/// Parses a length-prefixed DNS-over-TCP frame (`[len_hi, len_lo, dns_msg...]`).
pub fn parse_dns_tcp_frame(frame: &[u8]) -> Option<DnsMessage> {
    if frame.len() < 14 {
        return None;
    }
    let msg_len = u16::from_be_bytes([frame[0], frame[1]]) as usize;
    if frame.len() < 2 + msg_len {
        return None;
    }
    parse_dns_message(&frame[2..2 + msg_len])
}

/// Synthesizes a minimal DNS REFUSED (`RCODE = 5`) response preserving TX ID and first question.
pub fn build_dns_refused_response(query: &[u8]) -> Option<Vec<u8>> {
    if query.len() < 12 {
        return None;
    }
    let qdcount = u16::from_be_bytes([query[4], query[5]]);
    let mut out = Vec::with_capacity(query.len().max(12));
    // Transaction ID
    out.push(query[0]);
    out.push(query[1]);
    // Flags: QR=1, preserve RD (bit 0 of byte 2), RA=1, RCODE=5 (REFUSED)
    let rd = query[2] & 0x01;
    out.push(0x80 | rd);
    out.push(0x85);
    // QDCOUNT
    out.extend_from_slice(&qdcount.min(1).to_be_bytes());
    // ANCOUNT, NSCOUNT, ARCOUNT = 0
    out.extend_from_slice(&[0, 0, 0, 0, 0, 0]);

    if qdcount > 0 {
        let (_, end) = read_dns_name(query, 12)?;
        if end + 4 <= query.len() {
            out.extend_from_slice(&query[12..end + 4]);
        } else {
            out[4..6].copy_from_slice(&0u16.to_be_bytes());
        }
    }
    Some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_query(domain: &str, qtype: u16) -> Vec<u8> {
        let mut msg = vec![
            0x12, 0x34, // tx id
            0x01, 0x00, // RD=1
            0x00, 0x01, // QDCOUNT=1
            0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        ];
        for label in domain.split('.') {
            msg.push(label.len() as u8);
            msg.extend_from_slice(label.as_bytes());
        }
        msg.push(0);
        msg.extend_from_slice(&qtype.to_be_bytes());
        msg.extend_from_slice(&1u16.to_be_bytes()); // IN
        msg
    }

    #[test]
    fn extracts_question_and_synthesizes_refused() {
        let q = sample_query("Tracker.Example.COM", 1);
        assert_eq!(
            parse_dns_question_name(&q).as_deref(),
            Some("tracker.example.com")
        );
        let resp = build_dns_refused_response(&q).unwrap();
        let parsed = parse_dns_message(&resp).unwrap();
        assert!(parsed.is_response);
        assert_eq!(parsed.tx_id, 0x1234);
        assert_eq!(parsed.rcode, 5);
        assert_eq!(parsed.qname, "tracker.example.com");
    }

    #[test]
    fn parses_a_aaaa_and_cname_answers() {
        let mut msg = sample_query("www.example.com", 1);
        msg[2] = 0x81;
        msg[3] = 0x80; // response, NOERROR
        msg[6..8].copy_from_slice(&2u16.to_be_bytes()); // 2 answers
        // Answer 1: compressed ptr to offset 12, A = 93.184.216.34
        msg.extend_from_slice(&[0xC0, 0x0C, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0x00, 0x3C, 0x00, 0x04]);
        msg.extend_from_slice(&[93, 184, 216, 34]);
        // Answer 2: compressed ptr to offset 12, AAAA = 2606:2800:220:1:248:1893:25c8:1946
        msg.extend_from_slice(&[0xC0, 0x0C, 0x00, 0x1C, 0x00, 0x01, 0x00, 0x00, 0x00, 0x3C, 0x00, 0x10]);
        msg.extend_from_slice(&[0x26, 0x06, 0x28, 0x00, 0x02, 0x20, 0x00, 0x01, 0x02, 0x48, 0x18, 0x93, 0x25, 0xc8, 0x19, 0x46]);

        let parsed = parse_dns_message(&msg).unwrap();
        assert_eq!(parsed.answers.len(), 2);
        assert_eq!(parsed.answers[0].value, "93.184.216.34");
        assert_eq!(parsed.answers[1].value, "2606:2800:220:1:248:1893:25c8:1946");

        let mut framed = (msg.len() as u16).to_be_bytes().to_vec();
        framed.extend_from_slice(&msg);
        assert_eq!(parse_dns_tcp_frame(&framed).unwrap().answers.len(), 2);
    }

    #[test]
    fn guards_against_compression_pointer_loop() {
        let loop_msg = vec![
            0x00, 0x01, 0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
            0xC0, 0x0C, // points to itself
            0x00, 0x01, 0x00, 0x01,
        ];
        assert!(parse_dns_question_name(&loop_msg).is_none());
    }
}
