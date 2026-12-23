//! Method 1: ask for the remainder directly.
//! Simple to write, but the synthesis tool has to build a divider for it.

use crate::{MAX_X, Q};

#[derive(Debug)]
pub struct Baseline {
    pub quotient: u32,
    pub product: u32,
    pub result: u32,
}

pub fn reduce(x: u32) -> Baseline {
    assert!(x <= MAX_X);
    // `let` makes a constant, like `const auto` in C++. Changing it needs `let mut`.
    let quotient = x / Q;
    let product = quotient * Q;
    // The last expression has no semicolon: that is the return value.
    Baseline { quotient, product, result: x % Q }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn worked_example_from_notes() {
        let r = reduce(5_000_000);
        assert_eq!((r.quotient, r.product, r.result), (1501, 4_996_829, 3171));
    }
}
