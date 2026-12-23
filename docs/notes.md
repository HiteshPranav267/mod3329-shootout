# Notes: four ways to compute x mod 3329

## The problem

ML-KEM does all its arithmetic modulo q = 3329. After multiplying two reduced values
the product can be as large as 3328 × 3328 = 11,075,584, and it has to come back down
to 0..3328. That is a remainder, and a remainder normally needs a divider, which is big
and slow in hardware. The three tricks below avoid the divider.

All four methods here accept any 24-bit x (0 to 16,777,215), which covers every product.

Where q comes from: FIPS 203 (published 13 August 2024) gives q = 3329 = 2^8 · 13 + 1.
https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.203.pdf

The x used throughout is **5,000,000**, whose answer is 3171. For a case that needs the
final correction, use **11,075,583** = 3327 × 3329, whose answer is 0.

## 1. Plain %

    5,000,000 / 3329  = 1501 (rounded down)
    1501 × 3329       = 4,996,829
    5,000,000 − that  = 3171

Valid for any x. The Rust uses `/` and `%`, so this is also the reference answer.

## 2. Barrett: multiply instead of divide

**Small example, mod 7, in decimal.** Dividing by 7 is hard but dividing by 100 is easy:
just drop two digits. Since 100 / 7 = 14.28..., use 14.

    50 mod 7:  50 × 14 = 700 -> drop two digits -> 7.   50 − 7×7 = 1.  Correct.
    49 mod 7:  49 × 14 = 686 -> drop two digits -> 6.   49 − 6×7 = 7.  Too big, subtract 7 -> 0.

Rounding 14.28 down to 14 makes the quotient slightly low, so sometimes one more
subtraction is needed.

**The constant.** In binary, drop bits instead of digits. x has 24 bits, so use 2^24:

    2^24 / 3329 = 16,777,216 / 3329 = 5039.716...   -> M = 5039
    check: 5039 × 3329 = 16,774,831, and 16,777,216 − 16,774,831 = 2385, which is below 3329

**Why one correction is enough.** The part we threw away is 0.716..., so

    x × 5039 / 2^24  =  x / 3329  −  x × 0.716... / 2^24

For x below 2^24 the last term is less than 1. So the estimate is either exact or one too
small, and x − estimate × 3329 is always below 2 × 3329 = 6658.

**Worked:**

    5,000,000 × 5039 = 25,195,000,000 -> drop 24 bits -> 1501 -> remainder 3171. No correction.
    11,075,583 × 5039 = 55,809,862,737 -> drop 24 bits -> 3326 (true value 3327)
        11,075,583 − 3326 × 3329 = 3329 -> correction -> 0

Valid range as built: 0 to 2^24 − 1.

## 3. Montgomery: make the low bits zero, then drop them

**Small example, mod 7, in decimal, with R = 10.** Take 23. Adding multiples of 7 does not
change the remainder, so add enough 7s to make the last digit 0:

    23 + 1×7 = 30 -> drop the 0 -> 3

But 23 mod 7 is 2, not 3. Dropping the 0 divided by 10, so we got **23 / 10 mod 7**.
Check: 3 × 10 = 30, and 30 mod 7 = 2. That is the extra factor.

**How many times to add q?** With R = 2^16, we need x + m × 3329 to end in 16 zero bits.
That works if m = x × (−1/3329) mod 2^16, so we need a number N with 3329 × N = −1 mod 2^16.
The shape of 3329 gives it to us:

    3329 = 3328 + 1  and  3328 = 13 × 2^8
    (3328 + 1)(3328 − 1) = 3328² − 1 = 169 × 2^16 − 1

169 × 2^16 is zero mod 2^16, so 3329 × 3327 = −1 mod 2^16, and **N = 3327**.

**Why one correction is enough.** If x is below 3329 × 2^16, and m is below 2^16, then
(x + m × 3329) / 2^16 is below 3329 + 3329 = 6658.

**Taking the factor out.** One pass gives x / R. Multiply by R² and do another pass:

    (x / R) × R² / R = x

R² mod 3329, by hand:

    65,536 = 19 × 3329 + 2285              so R  mod 3329 = 2285
    2285² = 5,221,225 = 1568 × 3329 + 1353  so R² mod 3329 = 1353

**Worked:**

    pass 1:  low 16 bits of 5,000,000 = 19,264
             m = 19,264 × 3327 mod 2^16 = 62,656
             5,000,000 + 62,656 × 3329 = 213,581,824 = 3259 × 2^16
             -> 3259, which is x / 2^16 mod 3329, not the answer yet
    scale:   3259 × 1353 = 4,409,427
    pass 2:  same steps -> 3171

Real designs avoid the second pass. They keep values multiplied by R the whole time, so the
division by R cancels by itself. Here both passes are kept so that all four methods give the
same output.

Valid range: one pass takes any input below 3329 × 2^16 = 218,169,344.

Cross-check: the Kyber reference code uses `QINV = -3327` and `MONT = -1044` with R = 2^16.
It subtracts m × q where we add it, which flips the sign, and −1044 + 3329 = 2285.
https://github.com/pq-crystals/kyber/blob/main/ref/reduce.h

## 4. Shift and add: fold the top bits down

**Small example, mod 97, in decimal.** 100 leaves remainder 3. So every hundred is worth 3:

    1234 = 12 × 100 + 34  ->  12 × 3 + 34 = 70.   And 1234 mod 97 = 70.

**The constant.** 3329 is close to 2^12 = 4096:

    3329 = 4096 − 512 − 256 + 1   so   2^12 leaves remainder 512 + 256 − 1 = 767

Split x into high (bits 12 and up) and low (bits 0 to 11). Then x can be replaced by
high × 767 + low, which is `(high << 9) + (high << 8) − high + low`. No multiplier.

**How many folds?** Largest possible value after each one, starting from any 24-bit x:

| Fold | Largest high | Value is at most | Bits |
|---|---|---|---|
| 1 | 4095 | 3,144,960 | 22 |
| 2 | 767 | 592,384 | 20 |
| 3 | 144 | 114,543 | 17 |
| 4 | 27 | 24,804 | 15 |
| 5 | 6 | 8,697 | 14 |
| 6 | 2 | 4,862 | 13 |

Each bound is high × 767 + 4095. In fold 6, high = 2 only leaves room for low up to 505, so
the worst case there is high = 1. After six folds the value is below 6658, so one correction
finishes it. After five the bound is 8,697, too big to promise that.

**Worked:** 5,000,000 -> 938,620 -> 176,279 -> 33,132 -> 6500 -> 3171 -> 3171.

Valid range as built: 0 to 2^24 − 1.

## Rust ideas met so far, next to C++

| Rust | C++ |
|---|---|
| `let` cannot change, `let mut` can | `const auto` and `auto` |
| Last line without `;` is the return value | `return ...;` |
| `x as u64` must be written | `uint32_t * uint32_t` silently stays 32 bits and wraps |
| Overflow stops the program in a debug build | unsigned overflow wraps silently |
| `if` gives a value | `a ? b : c` |
| `match` on a number with `_` for the rest | `switch` with `default`, but no fall-through |
| `#[derive(Debug, PartialEq)]` | writing `operator<<` and `operator==` |
| `[Fold; 6]` | `std::array<Fold, 6>` |
| Tests live in the same file under `#[cfg(test)]` | a separate test file and framework |

## How the page gets its numbers

`cargo run --bin build_ui` compiles the same Rust to WebAssembly and saves it in
`ui/model.js`. The page asks Rust for each intermediate value and only formats it.
