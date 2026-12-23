//! Four ways to compute x mod 3329.
//!
//! Every function returns a struct holding each intermediate value, not just the
//! answer. In hardware those intermediates are the wires, so the UI can show them
//! now and the RTL can be compared against them later.

pub mod barrett;
pub mod baseline;
pub mod fold;
pub mod montgomery;
pub mod survey;
pub mod wasm;

/// The ML-KEM prime (FIPS 203). Also 13 * 256 + 1.
pub const Q: u32 = 3329;

/// Largest product of two reduced values: 3328 * 3328.
pub const MAX_PRODUCT: u32 = (Q - 1) * (Q - 1);

/// Largest input accepted here: any 24-bit number.
pub const MAX_X: u32 = (1 << 24) - 1;

/// The last step shared by Barrett, Montgomery and fold: one comparison and at most
/// one subtraction. It is only enough if `before` is below 2 * Q.
///
/// `#[derive(...)]` asks the compiler to write the copy, compare and print code.
/// In C++ you would get the copy for free, but write operator== and operator<< yourself.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Correction {
    pub before: u32,
    pub applied: bool,
    pub after: u32,
}

pub fn subtract_q_once(before: u32) -> Correction {
    // Stops the program if a method ever breaks its promise, instead of hiding it.
    assert!(before < 2 * Q, "one subtraction is not enough for {before}");
    let applied = before >= Q;
    // `if` gives back a value in Rust, like C++'s  applied ? before - Q : before
    let after = if applied { before - Q } else { before };
    Correction { before, applied, after }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Chosen inputs only: edges, values either side of a multiple of Q, and the
    /// examples worked by hand in docs/notes.md.
    const CHOSEN: [u32; 16] = [
        0, 1, 3328, 3329, 3330, 6657, 6658, 65_535, 65_536, 1_000_000, 5_000_000,
        9_000_000, 11_075_582, 11_075_583, MAX_PRODUCT, MAX_X,
    ];

    #[test]
    fn all_four_agree_on_chosen_inputs() {
        for x in CHOSEN {
            let expected = x % Q;
            assert_eq!(baseline::reduce(x).result, expected, "baseline, x = {x}");
            assert_eq!(barrett::reduce(x).last.after, expected, "barrett, x = {x}");
            assert_eq!(montgomery::reduce(x).second.last.after, expected, "montgomery, x = {x}");
            assert_eq!(fold::reduce(x).last.after, expected, "fold, x = {x}");
        }
    }

    #[test]
    fn correction_edges() {
        assert_eq!(subtract_q_once(3328), Correction { before: 3328, applied: false, after: 3328 });
        assert_eq!(subtract_q_once(3329), Correction { before: 3329, applied: true, after: 0 });
        assert_eq!(subtract_q_once(6657), Correction { before: 6657, applied: true, after: 3328 });
    }

    #[test]
    #[should_panic]
    fn correction_refuses_values_it_cannot_fix() {
        subtract_q_once(6658);
    }
}
