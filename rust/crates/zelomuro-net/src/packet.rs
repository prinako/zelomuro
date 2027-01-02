// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::net::IpAddr;

pub const PROTO_TCP: u8 = 6;
pub const PROTO_UDP: u8 = 17;

pub const TCP_FIN: u8 = 0x01;
pub const TCP_SYN: u8 = 0x02;
pub const TCP_RST: u8 = 0x04;
pub const TCP_PSH: u8 = 0x08;
pub const TCP_ACK: u8 = 0x10;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum IpVersion {
    V4,
    V6,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ParsedPacket {
    pub version: IpVersion,
    pub protocol: u8,
    pub src_ip: String,
    pub dst_ip: String,
    pub src_port: u16,
    pub dst_port: u16,
    pub ip_header_len: usize,
    pub transport_header_len: usize,
    pub payload_offset: usize,
    pub payload_len: usize,
    pub total_len: usize,
    pub tcp_flags: u8,
    pub tcp_seq: u32,
    pub tcp_ack: u32,
}

impl ParsedPacket {
    pub fn src_addr(&self) -> Option<IpAddr> {
        self.src_ip.parse().ok()
    }

    pub fn dst_addr(&self) -> Option<IpAddr> {
        self.dst_ip.parse().ok()
    }
}

/// Zero-copy parser for raw IPv4 and IPv6 packets carrying TCP or UDP.
pub fn parse_ip_packet(raw: &[u8]) -> Option<ParsedPacket> {
    if raw.is_empty() {
        return None;
    }
    match raw[0] >> 4 {
        4 => parse_ipv4(raw),
        6 => parse_ipv6(raw),
        _ => None,
    }
}

fn parse_ipv4(raw: &[u8]) -> Option<ParsedPacket> {
    if raw.len() < 20 {
        return None;
    }
    let ihl = ((raw[0] & 0x0F) as usize) * 4;
    if ihl < 20 || raw.len() < ihl {
        return None;
    }
    let total_len = u16::from_be_bytes([raw[2], raw[3]]) as usize;
    let clamped_len = if total_len == 0 || total_len > raw.len() {
        raw.len()
    } else {
        total_len
    };
    if clamped_len < ihl {
        return None;
    }
    let proto = raw[9];
    let src_ip = std::net::Ipv4Addr::new(raw[12], raw[13], raw[14], raw[15]).to_string();
    let dst_ip = std::net::Ipv4Addr::new(raw[16], raw[17], raw[18], raw[19]).to_string();
    parse_transport(
        raw,
        IpVersion::V4,
        proto,
        ihl,
        clamped_len,
        src_ip,
        dst_ip,
    )
}

fn parse_ipv6(raw: &[u8]) -> Option<ParsedPacket> {
    if raw.len() < 40 {
        return None;
    }
    let payload_len = u16::from_be_bytes([raw[4], raw[5]]) as usize;
    let total_len = (40 + payload_len).min(raw.len());
    let mut next_header = raw[6];
    let mut offset = 40usize;

    // Walk standard IPv6 extension headers (capped to avoid malformed loops).
    for _ in 0..8 {
        match next_header {
            0 | 43 | 60 => {
                // Hop-by-Hop, Routing, Destination Options
                if offset + 2 > total_len {
                    return None;
                }
                next_header = raw[offset];
                let ext_len = (raw[offset + 1] as usize + 1) * 8;
                offset = offset.checked_add(ext_len)?;
                if offset > total_len {
                    return None;
                }
            }
            44 => {
                // Fragment header (fixed 8 bytes); only parse offset-0 fragments
                if offset + 8 > total_len {
                    return None;
                }
                let frag_off = u16::from_be_bytes([raw[offset + 2], raw[offset + 3]]) & 0xFFF8;
                if frag_off != 0 {
                    return None;
                }
                next_header = raw[offset];
                offset += 8;
            }
            _ => break,
        }
    }

    let mut src_bytes = [0u8; 16];
    let mut dst_bytes = [0u8; 16];
    src_bytes.copy_from_slice(&raw[8..24]);
    dst_bytes.copy_from_slice(&raw[24..40]);
    let src_ip = std::net::Ipv6Addr::from(src_bytes).to_string();
    let dst_ip = std::net::Ipv6Addr::from(dst_bytes).to_string();

    parse_transport(
        raw,
        IpVersion::V6,
        next_header,
        offset,
        total_len,
        src_ip,
        dst_ip,
    )
}

fn parse_transport(
    raw: &[u8],
    version: IpVersion,
    protocol: u8,
    ip_header_len: usize,
    total_len: usize,
    src_ip: String,
    dst_ip: String,
) -> Option<ParsedPacket> {
    match protocol {
        PROTO_TCP => {
            if ip_header_len + 20 > total_len {
                return None;
            }
            let t = &raw[ip_header_len..total_len];
            let src_port = u16::from_be_bytes([t[0], t[1]]);
            let dst_port = u16::from_be_bytes([t[2], t[3]]);
            let tcp_seq = u32::from_be_bytes([t[4], t[5], t[6], t[7]]);
            let tcp_ack = u32::from_be_bytes([t[8], t[9], t[10], t[11]]);
            let data_offset = ((t[12] >> 4) as usize) * 4;
            if data_offset < 20 || ip_header_len + data_offset > total_len {
                return None;
            }
            let tcp_flags = t[13];
            let payload_offset = ip_header_len + data_offset;
            Some(ParsedPacket {
                version,
                protocol,
                src_ip,
                dst_ip,
                src_port,
                dst_port,
                ip_header_len,
                transport_header_len: data_offset,
                payload_offset,
                payload_len: total_len - payload_offset,
                total_len,
                tcp_flags,
                tcp_seq,
                tcp_ack,
            })
        }
        PROTO_UDP => {
            if ip_header_len + 8 > total_len {
                return None;
            }
            let u = &raw[ip_header_len..total_len];
            let src_port = u16::from_be_bytes([u[0], u[1]]);
            let dst_port = u16::from_be_bytes([u[2], u[3]]);
            let udp_len = u16::from_be_bytes([u[4], u[5]]) as usize;
            let payload_offset = ip_header_len + 8;
            let end = if udp_len >= 8 && ip_header_len + udp_len <= total_len {
                ip_header_len + udp_len
            } else {
                total_len
            };
            Some(ParsedPacket {
                version,
                protocol,
                src_ip,
                dst_ip,
                src_port,
                dst_port,
                ip_header_len,
                transport_header_len: 8,
                payload_offset,
                payload_len: end - payload_offset,
                total_len: end,
                tcp_flags: 0,
                tcp_seq: 0,
                tcp_ack: 0,
            })
        }
        _ => None,
    }
}

fn internet_checksum(mut sum: u32, data: &[u8]) -> u16 {
    let mut i = 0;
    while i + 1 < data.len() {
        sum += u16::from_be_bytes([data[i], data[i + 1]]) as u32;
        i += 2;
    }
    if i < data.len() {
        sum += (data[i] as u32) << 8;
    }
    while (sum >> 16) != 0 {
        sum = (sum & 0xFFFF) + (sum >> 16);
    }
    !(sum as u16)
}

fn pseudo_header_sum(src: IpAddr, dst: IpAddr, proto: u8, len: u32) -> Option<u32> {
    match (src, dst) {
        (IpAddr::V4(s), IpAddr::V4(d)) => {
            let mut sum = 0u32;
            let sb = s.octets();
            let db = d.octets();
            sum += u16::from_be_bytes([sb[0], sb[1]]) as u32;
            sum += u16::from_be_bytes([sb[2], sb[3]]) as u32;
            sum += u16::from_be_bytes([db[0], db[1]]) as u32;
            sum += u16::from_be_bytes([db[2], db[3]]) as u32;
            sum += proto as u32;
            sum += len;
            Some(sum)
        }
        (IpAddr::V6(s), IpAddr::V6(d)) => {
            let mut sum = 0u32;
            for chunk in s.octets().chunks_exact(2) {
                sum += u16::from_be_bytes([chunk[0], chunk[1]]) as u32;
            }
            for chunk in d.octets().chunks_exact(2) {
                sum += u16::from_be_bytes([chunk[0], chunk[1]]) as u32;
            }
            sum += len;
            sum += proto as u32;
            Some(sum)
        }
        _ => None,
    }
}

fn write_ip_header(buf: &mut Vec<u8>, src: IpAddr, dst: IpAddr, proto: u8, l4_len: usize) -> Option<()> {
    match (src, dst) {
        (IpAddr::V4(s), IpAddr::V4(d)) => {
            let total_len = (20 + l4_len) as u16;
            let mut h = [0u8; 20];
            h[0] = 0x45;
            h[2..4].copy_from_slice(&total_len.to_be_bytes());
            h[8] = 64; // TTL
            h[9] = proto;
            h[12..16].copy_from_slice(&s.octets());
            h[16..20].copy_from_slice(&d.octets());
            let csum = internet_checksum(0, &h);
            h[10..12].copy_from_slice(&csum.to_be_bytes());
            buf.extend_from_slice(&h);
            Some(())
        }
        (IpAddr::V6(s), IpAddr::V6(d)) => {
            let mut h = [0u8; 40];
            h[0] = 0x60;
            h[4..6].copy_from_slice(&(l4_len as u16).to_be_bytes());
            h[6] = proto;
            h[7] = 64; // Hop limit
            h[8..24].copy_from_slice(&s.octets());
            h[24..40].copy_from_slice(&d.octets());
            buf.extend_from_slice(&h);
            Some(())
        }
        _ => None,
    }
}

/// Builds a raw IPv4/IPv6 + UDP packet ready to write to the TUN fd.
pub fn build_udp_packet(
    src_ip: IpAddr,
    src_port: u16,
    dst_ip: IpAddr,
    dst_port: u16,
    payload: &[u8],
) -> Option<Vec<u8>> {
    let udp_len = 8 + payload.len();
    let mut out = Vec::with_capacity(40 + udp_len);
    write_ip_header(&mut out, src_ip, dst_ip, PROTO_UDP, udp_len)?;
    let udp_start = out.len();
    out.extend_from_slice(&src_port.to_be_bytes());
    out.extend_from_slice(&dst_port.to_be_bytes());
    out.extend_from_slice(&(udp_len as u16).to_be_bytes());
    out.extend_from_slice(&[0, 0]);
    out.extend_from_slice(payload);

    let psum = pseudo_header_sum(src_ip, dst_ip, PROTO_UDP, udp_len as u32)?;
    let mut csum = internet_checksum(psum, &out[udp_start..]);
    if csum == 0 && matches!(src_ip, IpAddr::V6(_)) {
        csum = 0xFFFF;
    }
    out[udp_start + 6..udp_start + 8].copy_from_slice(&csum.to_be_bytes());
    Some(out)
}

/// Builds a raw IPv4/IPv6 + TCP packet ready to write to the TUN fd.
#[allow(clippy::too_many_arguments)]
pub fn build_tcp_packet(
    src_ip: IpAddr,
    src_port: u16,
    dst_ip: IpAddr,
    dst_port: u16,
    seq: u32,
    ack: u32,
    flags: u8,
    window: u16,
    payload: &[u8],
) -> Option<Vec<u8>> {
    let tcp_len = 20 + payload.len();
    let mut out = Vec::with_capacity(40 + tcp_len);
    write_ip_header(&mut out, src_ip, dst_ip, PROTO_TCP, tcp_len)?;
    let tcp_start = out.len();
    out.extend_from_slice(&src_port.to_be_bytes());
    out.extend_from_slice(&dst_port.to_be_bytes());
    out.extend_from_slice(&seq.to_be_bytes());
    out.extend_from_slice(&ack.to_be_bytes());
    out.push(0x50); // data offset = 5 (20 bytes)
    out.push(flags);
    out.extend_from_slice(&window.to_be_bytes());
    out.extend_from_slice(&[0, 0, 0, 0]); // checksum + urgent ptr
    out.extend_from_slice(payload);

    let psum = pseudo_header_sum(src_ip, dst_ip, PROTO_TCP, tcp_len as u32)?;
    let csum = internet_checksum(psum, &out[tcp_start..]);
    out[tcp_start + 16..tcp_start + 18].copy_from_slice(&csum.to_be_bytes());
    Some(out)
}

/// Synthesizes a TCP RST response to immediately refuse a blocked outbound TCP packet.
pub fn build_tcp_rst(pkt: &ParsedPacket) -> Option<Vec<u8>> {
    if pkt.protocol != PROTO_TCP {
        return None;
    }
    let src = pkt.dst_addr()?;
    let dst = pkt.src_addr()?;
    let is_ack = (pkt.tcp_flags & TCP_ACK) != 0;
    let is_syn = (pkt.tcp_flags & TCP_SYN) != 0;
    let is_fin = (pkt.tcp_flags & TCP_FIN) != 0;
    let (seq, ack, flags) = if is_ack {
        (pkt.tcp_ack, 0, TCP_RST)
    } else {
        let mut inc = pkt.payload_len as u32;
        if is_syn {
            inc = inc.wrapping_add(1);
        }
        if is_fin {
            inc = inc.wrapping_add(1);
        }
        (0, pkt.tcp_seq.wrapping_add(inc), TCP_RST | TCP_ACK)
    };
    build_tcp_packet(src, pkt.dst_port, dst, pkt.src_port, seq, ack, flags, 0, &[])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trips_ipv4_udp_packet() {
        let raw = build_udp_packet(
            "10.0.0.1".parse().unwrap(),
            54321,
            "8.8.8.8".parse().unwrap(),
            53,
            b"hello",
        )
        .unwrap();
        let parsed = parse_ip_packet(&raw).unwrap();
        assert_eq!(parsed.version, IpVersion::V4);
        assert_eq!(parsed.protocol, PROTO_UDP);
        assert_eq!(parsed.src_ip, "10.0.0.1");
        assert_eq!(parsed.dst_ip, "8.8.8.8");
        assert_eq!(parsed.src_port, 54321);
        assert_eq!(parsed.dst_port, 53);
        assert_eq!(parsed.payload_len, 5);
        assert_eq!(&raw[parsed.payload_offset..parsed.payload_offset + parsed.payload_len], b"hello");
    }

    #[test]
    fn round_trips_ipv6_tcp_and_builds_rst() {
        let raw = build_tcp_packet(
            "fd00::1".parse().unwrap(),
            40000,
            "2001:4860:4860::8888".parse().unwrap(),
            443,
            100,
            0,
            TCP_SYN,
            65535,
            &[],
        )
        .unwrap();
        let parsed = parse_ip_packet(&raw).unwrap();
        assert_eq!(parsed.version, IpVersion::V6);
        assert_eq!(parsed.protocol, PROTO_TCP);
        assert_eq!(parsed.tcp_flags, TCP_SYN);

        let rst_raw = build_tcp_rst(&parsed).unwrap();
        let rst = parse_ip_packet(&rst_raw).unwrap();
        assert_eq!(rst.src_port, 443);
        assert_eq!(rst.dst_port, 40000);
        assert_eq!(rst.tcp_flags, TCP_RST | TCP_ACK);
        assert_eq!(rst.tcp_ack, 101);
    }

    #[test]
    fn rejects_malformed_packets() {
        assert!(parse_ip_packet(&[]).is_none());
        assert!(parse_ip_packet(&[0x45; 10]).is_none());
        assert!(parse_ip_packet(&[0x75; 40]).is_none());
    }
}
