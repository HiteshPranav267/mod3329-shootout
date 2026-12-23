//! Method 4: shift and add. Because 3329 = 2^12 - 2^9 - 2^8 + 1, the number 2^12 leaves
//! remainder 2^9 + 2^8 - 1 = 767. So the bits above bit 11 can be folded back down
//! using only shifts and adds. Six folds are enough for every 24-bit x.

use crate::{Correction, MAX_X, subtract_q_once};

pub const FOLDS: usize = 6;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Fold {
    pub high: u32,  // bits 12 and up
    pub low: u32,   // bits 11 to 0
    pub value: u32, // high * 767 + low, built from shifts
}

#[derive(Debug)]
pub struct FoldTrace {
    pub folds: [Fold; FOLDS], // fixed size, like std::array<Fold, 6>
    pub last: Correction,
}

pub fn fold_once(v: u32) -> Fold {
    let high = v >> 12;
    let low = v & 0xFFF;
    let value = (high << 9) + (high << 8) - high + low;
    Fold { high, low, value }
}

pub fn reduce(x: u32) -> FoldTrace {
    assert!(x <= MAX_X);
    let mut folds = [Fold { high: 0, low: 0, value: 0 }; FOLDS];
    let mut v = x;
    // Always six rounds, even when v is already small: hardware has a fixed number of
    // stages. `iter_mut` walks the array by reference, like `for (auto& f : folds)`.
    for f in folds.iter_mut() {
        *f = fold_once(v);
        v = f.value;
    }
    FoldTrace { folds, last: subtract_q_once(v) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn worked_example_from_notes() {
        let r = reduce(5_000_000);
        assert_eq!(r.folds[0], Fold { high: 1220, low: 2880, value: 938_620 });
        let values = r.folds.map(|f| f.value); // |f| ... is a lambda, C++ [](auto f){ ... }
        assert_eq!(values, [938_620, 176_279, 33_132, 6500, 3171, 3171]);
        assert_eq!(r.last, Correction { before: 3171, applied: false, after: 3171 });
    }

    #[test]
    fn worked_example_with_correction() {
        let r = reduce(11_075_583);
        let values = r.folds.map(|f| f.value);
        assert_eq!(values, [2_077_296, 389_493, 73_238, 16_645, 3329, 3329]);
        assert_eq!(r.last, Correction { before: 3329, applied: true, after: 0 });
    }
}
