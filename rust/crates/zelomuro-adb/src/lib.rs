// SPDX-License-Identifier: Apache-2.0
pub mod client;
pub mod keygen;
pub mod pairing;

pub use client::{
    build_adb_message, parse_adb_message, AdbCommand, AdbMessage, ADB_MAX_DATA, ADB_PROTOCOL_VERSION,
};
pub use keygen::{encode_adb_pubkey, format_adb_pubkey_line};
pub use pairing::{
    derive_pairing_key, PairingCipher, PairingPacketHeader, PairingPacketType, PeerInfo,
    PeerInfoType,
};
