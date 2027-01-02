// SPDX-License-Identifier: Apache-2.0
use aes_gcm::{
    aead::{Aead, KeyInit},
    Aes128Gcm, Nonce,
};
use sha2::{Digest, Sha256};
use zeroize::Zeroize;

pub const PAIRING_PROTOCOL_VERSION: u8 = 1;
pub const PEER_INFO_DATA_LEN: usize = 8192;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum PairingPacketType {
    Spake2Msg = 0,
    PeerInfo = 1,
}

impl PairingPacketType {
    pub fn from_u8(v: u8) -> Option<Self> {
        match v {
            0 => Some(Self::Spake2Msg),
            1 => Some(Self::PeerInfo),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PairingPacketHeader {
    pub version: u8,
    pub packet_type: PairingPacketType,
    pub payload_len: u32,
}

impl PairingPacketHeader {
    pub const LEN: usize = 6;

    pub fn encode(&self) -> [u8; Self::LEN] {
        let mut out = [0u8; Self::LEN];
        out[0] = self.version;
        out[1] = self.packet_type as u8;
        out[2..6].copy_from_slice(&self.payload_len.to_be_bytes());
        out
    }

    pub fn decode(bytes: &[u8]) -> Result<Self, String> {
        if bytes.len() < Self::LEN {
            return Err("pairing header too short".into());
        }
        let version = bytes[0];
        if version != PAIRING_PROTOCOL_VERSION {
            return Err(format!("unsupported pairing version {version}"));
        }
        let packet_type = PairingPacketType::from_u8(bytes[1])
            .ok_or_else(|| format!("unknown pairing packet type {}", bytes[1]))?;
        let payload_len = u32::from_be_bytes([bytes[2], bytes[3], bytes[4], bytes[5]]);
        if payload_len > 16384 {
            return Err("pairing payload too large".into());
        }
        Ok(Self {
            version,
            packet_type,
            payload_len,
        })
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum PeerInfoType {
    RsaPubKey = 0,
    DeviceGuid = 1,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PeerInfo {
    pub info_type: PeerInfoType,
    pub data: Vec<u8>,
}

impl PeerInfo {
    pub fn encode(&self) -> Result<Vec<u8>, String> {
        if self.data.len() > PEER_INFO_DATA_LEN {
            return Err("peer info exceeds 8192 bytes".into());
        }
        let mut out = vec![0u8; 1 + PEER_INFO_DATA_LEN];
        out[0] = self.info_type as u8;
        out[1..1 + self.data.len()].copy_from_slice(&self.data);
        Ok(out)
    }

    pub fn decode(bytes: &[u8]) -> Result<Self, String> {
        if bytes.len() != 1 + PEER_INFO_DATA_LEN {
            return Err("invalid peer info length".into());
        }
        let info_type = match bytes[0] {
            0 => PeerInfoType::RsaPubKey,
            1 => PeerInfoType::DeviceGuid,
            v => return Err(format!("unknown peer info type {v}")),
        };
        let end = bytes[1..]
            .iter()
            .rposition(|&b| b != 0)
            .map(|i| i + 1)
            .unwrap_or(0);
        Ok(Self {
            info_type,
            data: bytes[1..1 + end].to_vec(),
        })
    }
}

/// Derives the 16-byte AES-128-GCM pairing key using HKDF-SHA256 matching Android's
/// `adb pairing_auth` (`info = "adb pairing_auth aes-128-gcm key"`).
pub fn derive_pairing_key(ikm: &[u8]) -> [u8; 16] {
    // HKDF-Extract with zero salt (RFC 5869)
    let salt = [0u8; 32];
    let prk = hmac_sha256(&salt, ikm);
    // HKDF-Expand single block (T(1) = HMAC(prk, info || 0x01))
    let mut info = Vec::with_capacity(33);
    info.extend_from_slice(b"adb pairing_auth aes-128-gcm key");
    info.push(0x01);
    let okm = hmac_sha256(&prk, &info);
    let mut key = [0u8; 16];
    key.copy_from_slice(&okm[..16]);
    key
}

fn hmac_sha256(key: &[u8], data: &[u8]) -> [u8; 32] {
    let mut k = [0u8; 64];
    if key.len() > 64 {
        let h = Sha256::digest(key);
        k[..32].copy_from_slice(&h);
    } else {
        k[..key.len()].copy_from_slice(key);
    }
    let mut ipad = [0x36u8; 64];
    let mut opad = [0x5Cu8; 64];
    for i in 0..64 {
        ipad[i] ^= k[i];
        opad[i] ^= k[i];
    }
    let mut inner = Sha256::new();
    inner.update(ipad);
    inner.update(data);
    let ih = inner.finalize();

    let mut outer = Sha256::new();
    outer.update(opad);
    outer.update(ih);
    let out = outer.finalize();
    let mut arr = [0u8; 32];
    arr.copy_from_slice(&out);
    arr
}

/// Stateful AES-128-GCM cipher with monotonic 96-bit LE nonce matching `PairingAuthCtx`.
pub struct PairingCipher {
    key: [u8; 16],
    enc_seq: u64,
    dec_seq: u64,
}

impl Drop for PairingCipher {
    fn drop(&mut self) {
        self.key.zeroize();
    }
}

impl PairingCipher {
    pub fn from_shared_secret(ikm: &[u8]) -> Self {
        Self {
            key: derive_pairing_key(ikm),
            enc_seq: 0,
            dec_seq: 0,
        }
    }

    pub fn encrypt(&mut self, plaintext: &[u8]) -> Result<Vec<u8>, String> {
        let cipher = Aes128Gcm::new_from_slice(&self.key).map_err(|e| e.to_string())?;
        let mut nonce_bytes = [0u8; 12];
        nonce_bytes[..8].copy_from_slice(&self.enc_seq.to_le_bytes());
        self.enc_seq = self.enc_seq.wrapping_add(1);
        cipher
            .encrypt(Nonce::from_slice(&nonce_bytes), plaintext)
            .map_err(|e| e.to_string())
    }

    pub fn decrypt(&mut self, ciphertext: &[u8]) -> Result<Vec<u8>, String> {
        let cipher = Aes128Gcm::new_from_slice(&self.key).map_err(|e| e.to_string())?;
        let mut nonce_bytes = [0u8; 12];
        nonce_bytes[..8].copy_from_slice(&self.dec_seq.to_le_bytes());
        self.dec_seq = self.dec_seq.wrapping_add(1);
        cipher
            .decrypt(Nonce::from_slice(&nonce_bytes), ciphertext)
            .map_err(|_| "pairing decryption failed".into())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trips_pairing_header_and_encrypted_peer_info() {
        let h = PairingPacketHeader {
            version: PAIRING_PROTOCOL_VERSION,
            packet_type: PairingPacketType::PeerInfo,
            payload_len: 8209,
        };
        assert_eq!(PairingPacketHeader::decode(&h.encode()).unwrap(), h);

        let info = PeerInfo {
            info_type: PeerInfoType::RsaPubKey,
            data: b"AAAtestkey zelomuro@device".to_vec(),
        };
        let encoded = info.encode().unwrap();
        let mut tx = PairingCipher::from_shared_secret(b"shared-spake2-secret");
        let mut rx = PairingCipher::from_shared_secret(b"shared-spake2-secret");
        let ct = tx.encrypt(&encoded).unwrap();
        let pt = rx.decrypt(&ct).unwrap();
        assert_eq!(PeerInfo::decode(&pt).unwrap(), info);
    }
}
