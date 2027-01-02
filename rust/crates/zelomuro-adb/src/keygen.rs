// SPDX-License-Identifier: Apache-2.0
use base64::Engine;

/// Encodes an RSA-2048 public key modulus (`n`, big-endian 256 bytes) and exponent (`e`)
/// into Android's `RSAPublicKey` binary struct (524 bytes).
///
/// Layout: `len(u32 LE) | n0inv(u32 LE) | n[256] LE | rr[256] LE | exponent(u32 LE)`.
pub fn encode_adb_pubkey(modulus_be: &[u8], exponent: u32) -> Result<Vec<u8>, String> {
    const NUM_WORDS: usize = 64; // 2048 / 32
    const KEY_BYTES: usize = NUM_WORDS * 4;

    let trimmed = if modulus_be.len() == KEY_BYTES + 1 && modulus_be[0] == 0 {
        &modulus_be[1..]
    } else {
        modulus_be
    };
    if trimmed.len() != KEY_BYTES {
        return Err(format!("expected 256-byte RSA-2048 modulus, got {}", trimmed.len()));
    }

    // Little-endian modulus words
    let mut n = [0u32; NUM_WORDS];
    for i in 0..NUM_WORDS {
        let off = KEY_BYTES - (i + 1) * 4;
        n[i] = u32::from_be_bytes([trimmed[off], trimmed[off + 1], trimmed[off + 2], trimmed[off + 3]]);
    }

    // Compute n0inv = -n[0]^(-1) mod 2^32 using Newton's method
    let n0 = n[0];
    if n0 & 1 == 0 {
        return Err("RSA modulus must be odd".into());
    }
    let mut inv = 1u32;
    for _ in 0..5 {
        inv = inv.wrapping_mul(2u32.wrapping_sub(n0.wrapping_mul(inv)));
    }
    let n0inv = 0u32.wrapping_sub(inv);

    // Compute R^2 mod n via repeated doubling (2^(2*2048) mod n).
    let mut rr = [0u32; NUM_WORDS];
    rr[0] = 1;
    for _ in 0..(2 * 2048) {
        let mut carry = 0u64;
        for word in &mut rr {
            let v = ((*word as u64) << 1) | carry;
            *word = v as u32;
            carry = v >> 32;
        }
        if carry != 0 || cmp_ge(&rr, &n) {
            sub_in_place(&mut rr, &n);
        }
    }

    let mut out = Vec::with_capacity(4 + 4 + KEY_BYTES + KEY_BYTES + 4);
    out.extend_from_slice(&(NUM_WORDS as u32).to_le_bytes());
    out.extend_from_slice(&n0inv.to_le_bytes());
    for w in &n {
        out.extend_from_slice(&w.to_le_bytes());
    }
    for w in &rr {
        out.extend_from_slice(&w.to_le_bytes());
    }
    out.extend_from_slice(&exponent.to_le_bytes());
    Ok(out)
}

fn cmp_ge(a: &[u32; 64], b: &[u32; 64]) -> bool {
    for i in (0..64).rev() {
        if a[i] != b[i] {
            return a[i] > b[i];
        }
    }
    true
}

fn sub_in_place(a: &mut [u32; 64], b: &[u32; 64]) {
    let mut borrow = 0i64;
    for i in 0..64 {
        let diff = (a[i] as i64) - (b[i] as i64) - borrow;
        if diff < 0 {
            a[i] = (diff + (1i64 << 32)) as u32;
            borrow = 1;
        } else {
            a[i] = diff as u32;
            borrow = 0;
        }
    }
}

/// Formats an encoded `RSAPublicKey` as an ADB wire auth line (`base64 <user@host>\0`).
pub fn format_adb_pubkey_line(modulus_be: &[u8], exponent: u32, label: &str) -> Result<String, String> {
    let raw = encode_adb_pubkey(modulus_be, exponent)?;
    let b64 = base64::engine::general_purpose::STANDARD.encode(raw);
    Ok(format!("{b64} {label}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn encodes_524_byte_adb_rsa_struct() {
        let mut mod_be = vec![0u8; 256];
        mod_be[0] = 0xC1;
        mod_be[255] = 0x65; // odd
        let encoded = encode_adb_pubkey(&mod_be, 65537).unwrap();
        assert_eq!(encoded.len(), 524);
        assert_eq!(u32::from_le_bytes([encoded[0], encoded[1], encoded[2], encoded[3]]), 64);
        assert_eq!(
            u32::from_le_bytes([encoded[520], encoded[521], encoded[522], encoded[523]]),
            65537
        );
    }
}
