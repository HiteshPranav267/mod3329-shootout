//! Method 2: Barrett. Replace "divide by 3329" with "multiply by 5039, drop 24 bits".
//! Valid for every 24-bit x. See docs/notes.md for why the quotient is at most 1 low.

use crate::{Correction, MAX_X, Q, subtract_q_once};

pub const SHIFT: u32 = 24;

/// floor(2^24 / 3329) = 5039, worked out by the compiler (like C++ constexpr).
pub const M: u32 = (1 << SHIFT) / Q;

#[derive(Debug)]
pub struct Barrett {
    pub product: u64,  // x * 5039, up to 37 bits, so it does not fit in a u32
    pub quotient: u32, // estimate of x / 3329: exact, or 1 too small
    pub multiple: u32, // quotient * 3329
    pub last: Correction,
}

pub fn reduce(x: u32) -> Barrett {
    assert!(x <= MAX_X);
    // Rust never widens a number silently. C++ would do u32 * u32 in 32 bits and wrap;
    // here `as u64` is written out, much like sizing a wire in SystemVerilog.
    let product = x as u64 * M as u64;
    let quotient = (product >> SHIFT) as u32;
    let multiple = quotient * Q;
    Barrett { product, quotient, multiple, last: subtract_q_once(x - multiple) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn constant_matches_notes() {
        assert_eq!(M, 5039);
    }

    #[test]
    fn worked_example_without_correction() {
        let r = reduce(5_000_000);
        assert_eq!((r.product, r.quotient, r.multiple), (25_195_000_000, 1501, 4_996_829));
        assert_eq!(r.last, Correction { before: 3171, applied: false, after: 3171 });
    }

    #[test]
    fn worked_example_with_correction() {
        // The true quotient is 3327. The estimate is 3326, one too small.
        let r = reduce(11_075_583);
        assert_eq!((r.product, r.quotient, r.multiple), (55_809_862_737, 3326, 11_072_254));
        assert_eq!(r.last, Correction { before: 3329, applied: true, after: 0 });
    }
}
