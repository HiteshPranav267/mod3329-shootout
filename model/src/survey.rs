//! Stage 2: run a method over a range of inputs and count what happens.
//! Used by the `exhaustive` program and by the page's "check every input" button.

use crate::{Correction, Q, barrett, fold, montgomery, subtract_q_once};

/// The things being checked. An `enum` is like C++ `enum class`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Method {
    Baseline,
    Barrett,
    Montgomery,
    Fold,
    /// Montgomery pass 1 alone. Its promise is different: result * 2^16 = x (mod 3329).
    MontgomeryOnePass,
    /// Shift and add stopped after five folds. Only promised up to 3328 * 3328.
    FiveFolds,
}

pub const METHODS: [Method; 6] = [
    Method::Baseline,
    Method::Barrett,
    Method::Montgomery,
    Method::Fold,
    Method::MontgomeryOnePass,
    Method::FiveFolds,
];

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Tally {
    pub inputs: u32,
    pub wrong: u32,
    pub corrected: u32,       // inputs where a final subtraction happened
    pub largest_before: u32,  // largest value seen just before the correction
}

impl Tally {
    pub fn merge(self, other: Tally) -> Tally {
        Tally {
            inputs: self.inputs + other.inputs,
            wrong: self.wrong + other.wrong,
            corrected: self.corrected + other.corrected,
            largest_before: self.largest_before.max(other.largest_before),
        }
    }

    fn note(&mut self, ok: bool, last: Correction) {
        self.inputs += 1;
        self.wrong += !ok as u32; // bool to 0 or 1
        self.corrected += last.applied as u32;
        self.largest_before = self.largest_before.max(last.before);
    }
}

/// Checks every x with from <= x < to.
///
/// The expected answer is a counter that goes 0, 1, ... 3328, 0, 1, ... as x goes up.
/// That is the definition of the remainder, so even the `%` method gets a real check.
pub fn check_range(method: Method, from: u32, to: u32) -> Tally {
    let mut tally = Tally::default(); // every field zero
    let mut expected = from % Q;
    for x in from..to {
        // `match` must cover every Method, or the program does not compile.
        match method {
            Method::Baseline => {
                let r = crate::baseline::reduce(x).result;
                tally.note(r == expected, Correction { before: r, applied: false, after: r });
            }
            Method::Barrett => {
                let last = barrett::reduce(x).last;
                tally.note(last.after == expected, last);
            }
            Method::Montgomery => {
                // Two corrections are possible here. This counts the second one;
                // the first is counted by MontgomeryOnePass.
                let last = montgomery::reduce(x).second.last;
                tally.note(last.after == expected, last);
            }
            Method::Fold => {
                let last = fold::reduce(x).last;
                tally.note(last.after == expected, last);
            }
            Method::MontgomeryOnePass => {
                let last = montgomery::one_pass(x).last;
                let times_r = last.after as u64 * montgomery::R as u64;
                let ok = last.after < Q && times_r % Q as u64 == expected as u64;
                tally.note(ok, last);
            }
            Method::FiveFolds => {
                // subtract_q_once stops the program if five folds are ever not enough.
                let last = subtract_q_once(fold::reduce(x).folds[4].value);
                tally.note(last.after == expected, last);
            }
        }
        expected = if expected == Q - 1 { 0 } else { expected + 1 };
    }
    tally
}

/// Largest value seen on each internal wire. Decides the bit widths in the RTL.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Widest {
    pub barrett_product: u64,
    pub barrett_quotient: u32,
    pub montgomery_multiple: u32,
    pub montgomery_sum: u32,
    pub montgomery_scaled: u32,
    pub folds: [u32; fold::FOLDS],
}

impl Widest {
    pub fn merge(self, o: Widest) -> Widest {
        let mut folds = self.folds;
        for (mine, theirs) in folds.iter_mut().zip(o.folds) {
            *mine = (*mine).max(theirs);
        }
        Widest {
            barrett_product: self.barrett_product.max(o.barrett_product),
            barrett_quotient: self.barrett_quotient.max(o.barrett_quotient),
            montgomery_multiple: self.montgomery_multiple.max(o.montgomery_multiple),
            montgomery_sum: self.montgomery_sum.max(o.montgomery_sum),
            montgomery_scaled: self.montgomery_scaled.max(o.montgomery_scaled),
            folds,
        }
    }
}

pub fn widest_in_range(from: u32, to: u32) -> Widest {
    let mut widest = Widest::default();
    for x in from..to {
        let b = barrett::reduce(x);
        let m = montgomery::reduce(x);
        widest = widest.merge(Widest {
            barrett_product: b.product,
            barrett_quotient: b.quotient,
            montgomery_multiple: m.first.multiple.max(m.second.multiple),
            montgomery_sum: m.first.sum.max(m.second.sum),
            montgomery_scaled: m.scaled,
            folds: fold::reduce(x).folds.map(|f| f.value),
        });
    }
    widest
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The full sweep is a separate program. This keeps a small piece in `cargo test`.
    #[test]
    fn first_ten_thousand_and_last_ten_thousand() {
        for m in METHODS {
            assert_eq!(check_range(m, 0, 10_000).wrong, 0, "{m:?}");
            assert_eq!(check_range(m, 11_065_585, 11_075_585).wrong, 0, "{m:?}");
        }
    }

    /// Above the ML-KEM range, is there an x where five folds are not enough?
    #[test]
    fn five_folds_fail_somewhere_above_the_range() {
        let first = (crate::MAX_PRODUCT + 1..=crate::MAX_X)
            .find(|&x| fold::reduce(x).folds[4].value >= 2 * Q);
        println!("first x that needs six folds: {first:?}");
        assert!(first.is_some());
    }

    #[test]
    fn splitting_a_range_changes_nothing() {
        let whole = check_range(Method::Barrett, 8_000_000, 8_020_000);
        let parts = check_range(Method::Barrett, 8_000_000, 8_007_777)
            .merge(check_range(Method::Barrett, 8_007_777, 8_020_000));
        assert_eq!(whole, parts);
    }
}
