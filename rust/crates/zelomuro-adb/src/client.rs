// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};

pub const ADB_PROTOCOL_VERSION: u32 = 0x0100_0001;
pub const ADB_MAX_DATA: u32 = 1024 * 1024;
pub const ADB_HEADER_LEN: usize = 24;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[repr(u32)]
pub enum AdbCommand {
    Sync = 0x434E_5953,
    Cnxn = 0x4E58_4E43,
    Auth = 0x4854_5541,
    Open = 0x4E45_504F,
    Okay = 0x5941_4B4F,
    Clse = 0x4553_4C43,
    Wrte = 0x4554_5257,
    Stls = 0x534C_5453,
}

impl AdbCommand {
    pub fn from_u32(v: u32) -> Option<Self> {
        match v {
            0x434E_5953 => Some(Self::Sync),
            0x4E58_4E43 => Some(Self::Cnxn),
            0x4854_5541 => Some(Self::Auth),
            0x4E45_504F => Some(Self::Open),
            0x5941_4B4F => Some(Self::Okay),
            0x4553_4C43 => Some(Self::Clse),
            0x4554_5257 => Some(Self::Wrte),
            0x534C_5453 => Some(Self::Stls),
            _ => None,
        }
    }
}

pub const AUTH_TOKEN: u32 = 1;
pub const AUTH_SIGNATURE: u32 = 2;
pub const AUTH_RSAPUBLICKEY: u32 = 3;
pub const STLS_VERSION: u32 = 0x0100_0000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AdbMessage {
    pub command: AdbCommand,
    pub arg0: u32,
    pub arg1: u32,
    pub data: Vec<u8>,
}

fn data_checksum(data: &[u8]) -> u32 {
    data.iter().fold(0u32, |acc, &b| acc.wrapping_add(b as u32))
}

/// Encodes an ADB transport message (24-byte little-endian header + payload).
pub fn build_adb_message(cmd: AdbCommand, arg0: u32, arg1: u32, data: &[u8]) -> Vec<u8> {
    let raw_cmd = cmd as u32;
    let magic = raw_cmd ^ 0xFFFF_FFFF;
    let csum = data_checksum(data);
    let mut out = Vec::with_capacity(ADB_HEADER_LEN + data.len());
    out.extend_from_slice(&raw_cmd.to_le_bytes());
    out.extend_from_slice(&arg0.to_le_bytes());
    out.extend_from_slice(&arg1.to_le_bytes());
    out.extend_from_slice(&(data.len() as u32).to_le_bytes());
    out.extend_from_slice(&csum.to_le_bytes());
    out.extend_from_slice(&magic.to_le_bytes());
    out.extend_from_slice(data);
    out
}

/// Decodes an ADB message from `buf`, verifying magic, payload bounds, and checksum.
/// Returns `Ok(Some((msg, bytes_consumed)))`, `Ok(None)` if incomplete, or `Err` on corruption.
pub fn parse_adb_message(buf: &[u8], verify_checksum: bool) -> Result<Option<(AdbMessage, usize)>, String> {
    if buf.len() < ADB_HEADER_LEN {
        return Ok(None);
    }
    let raw_cmd = u32::from_le_bytes([buf[0], buf[1], buf[2], buf[3]]);
    let arg0 = u32::from_le_bytes([buf[4], buf[5], buf[6], buf[7]]);
    let arg1 = u32::from_le_bytes([buf[8], buf[9], buf[10], buf[11]]);
    let len = u32::from_le_bytes([buf[12], buf[13], buf[14], buf[15]]) as usize;
    let csum = u32::from_le_bytes([buf[16], buf[17], buf[18], buf[19]]);
    let magic = u32::from_le_bytes([buf[20], buf[21], buf[22], buf[23]]);

    if magic != (raw_cmd ^ 0xFFFF_FFFF) {
        return Err("invalid ADB message magic".into());
    }
    if len > ADB_MAX_DATA as usize {
        return Err("ADB payload exceeds max data length".into());
    }
    let total = ADB_HEADER_LEN + len;
    if buf.len() < total {
        return Ok(None);
    }
    let cmd = AdbCommand::from_u32(raw_cmd).ok_or_else(|| format!("unknown ADB command: 0x{raw_cmd:08x}"))?;
    let data = buf[ADB_HEADER_LEN..total].to_vec();
    if verify_checksum && data_checksum(&data) != csum {
        return Err("ADB payload checksum mismatch".into());
    }
    Ok(Some((
        AdbMessage {
            command: cmd,
            arg0,
            arg1,
            data,
        },
        total,
    )))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trips_adb_cnxn_message() {
        let banner = b"host::features=shell_v2\0";
        let wire = build_adb_message(AdbCommand::Cnxn, ADB_PROTOCOL_VERSION, ADB_MAX_DATA, banner);
        let (msg, used) = parse_adb_message(&wire, true).unwrap().unwrap();
        assert_eq!(used, wire.len());
        assert_eq!(msg.command, AdbCommand::Cnxn);
        assert_eq!(msg.arg0, ADB_PROTOCOL_VERSION);
        assert_eq!(msg.data, banner);
    }

    #[test]
    fn rejects_corrupted_magic_and_checksum() {
        let mut wire = build_adb_message(AdbCommand::Open, 1, 0, b"shell:id\0");
        wire[ADB_HEADER_LEN] ^= 0x01;
        assert!(parse_adb_message(&wire, true).is_err());

        wire[20] ^= 0xFF;
        assert!(parse_adb_message(&wire, false).is_err());
    }
}
