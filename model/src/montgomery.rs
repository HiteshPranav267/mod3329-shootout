//! Method 3: Montgomery. Add a multiple of 3329 that makes the low 16 bits zero, then
//! drop them. Dropping 16 bits divides by R = 2^16, so ONE PASS GIVES x / R mod 3329,
//! NOT x mod 3329. A second pass takes the extra factor out again.
//! One pass is valid for any input below 3329 * 2^16 = 218,169,344.

use crate::{Correction, MAX_X, Q, subtract_q_once};

pub const R_BITS: u32 = 16;
pub const R: u32 = 1 << R_BITS;

/// The number with 3329 * Q_NEG_INV = -1 (mod 2^16). Derived in docs/notes.md.
pub const Q_NEG_INV: u32 = 3327;

/// R * R mod 3329 = 1353. Multiplying by this before the second pass cancels both
/// divisions by R: the one already done and the one the second pass will do.
pub const R_SQUARED: u32 = ((R as u64 * R as u64) % Q as u64) as u32;

#[derive(Debug)]
pub struct Pass {
    pub input: u32,
    pub low: u32,      // low 16 bits of the input
    pub m: u32,        // how many times to add 3329
    pub multiple: u32, // m * 3329
    pub sum: u32,      // input + multiple. Its low 16 bits are always zero
    pub last: Correction,
}

#[derive(Debug)]
pub struct Montgomery {
    pub first: Pass,  // first.last.after  = x / R mod 3329 (extra factor still there)
    pub scaled: u32,  // first.last.after * 1353
    pub second: Pass, // second.last.after = x mod 3329
}

/// One pass: returns input / R mod 3329.
pub fn one_pass(input: u32) -> Pass {
    assert!((input as u64) < Q as u64 * R as u64);
    let low = input % R;
    // low * 3327 is below 2^16 * 2^12 = 2^28, so a u32 is wide enough.
    let m = (low * Q_NEG_INV) % R;
    let multiple = m * Q;
    let sum = input + multiple;
    assert!(sum % R == 0, "the low 16 bits must cancel");
    Pass { input, low, m, multiple, sum, last: subtract_q_once(sum >> R_BITS) }
}

pub fn reduce(x: u32) -> Montgomery {
    assert!(x <= MAX_X);
    let first = one_pass(x);
    let scaled = first.last.after * R_SQUARED;
    let second = one_pass(scaled);
    Montgomery { first, scaled, second }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn constants_match_notes() {
        assert_eq!(R % Q, 2285);
        assert_eq!(R_SQUARED, 1353);
        // 3329 * 3327 + 1 is a multiple of 2^16, which is what "= -1 mod 2^16" means.
        assert_eq!((Q * Q_NEG_INV + 1) % R, 0);
    }

    #[test]
    fn worked_example_from_notes() {
        let r = reduce(5_000_000);
        let a = r.first;
        assert_eq!((a.low, a.m, a.multiple, a.sum), (19_264, 62_656, 208_581_824, 213_581_824));
        assert_eq!(a.last, Correction { before: 3259, applied: false, after: 3259 });
        assert_eq!(r.scaled, 4_409_427);
        let b = r.second;
        assert_eq!((b.low, b.m, b.multiple, b.sum), (18_515, 61_101, 203_405_229, 207_814_656));
        assert_eq!(b.last, Correction { before: 3171, applied: false, after: 3171 });
    }

    #[test]
    fn one_pass_leaves_the_extra_factor() {
        let pass = one_pass(5_000_000).last.after;
        assert_ne!(pass, 5_000_000 % Q);
        // Multiplying by R undoes the hidden division by R.
        assert_eq!((pass as u64 * R as u64) % Q as u64, 5_000_000 % Q as u64);
    }

    #[test]
    fn correction_can_happen_in_either_pass() {
        assert!(reduce(11_075_583).first.last.applied);
        assert!(reduce(11_075_584).second.last.applied);
    }
}
