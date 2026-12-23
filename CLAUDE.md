# mod3329-shootout

Four ways to compute x mod 3329 in hardware, compared fairly. 3329 is the prime used
by ML-KEM (FIPS 203).

## Key facts
- Input range: 0 to 3328 * 3328 = 11,075,584, so x fits in 24 bits
- Small enough to test every possible input
- 3329 = 13 * 256 + 1, which makes shift-and-add tricks possible

## Designs
1. Baseline: plain `%`, whatever the synthesis tool makes of it
2. Barrett: multiply by a precomputed reciprocal, then correct
3. Montgomery: note that the result carries an extra factor to account for
4. Shift-and-add, using the special form of 3329

## Stages
1. Rust model of each method, with the maths worked by hand
2. Exhaustive check of every input in Rust
3. SystemVerilog for each, same interface and same pipeline depth options
4. Exhaustive check of the RTL with Verilator
5. Synthesize all four with identical settings. Compare area, max frequency, latency
6. Rattle: prove one reducer (start with Barrett) returns exactly x mod 3329
7. README with one clear results table and which design I would choose, and why

## Rules
- Same tool, library, constraints and output range for every design.
- Educational only, not for real security.

## Status
23 Dec 2026
- Stages 1 to 4 done. Rust and RTL are both exhaustively tested for x = 0 to 11,075,584.
- Stage 5 done, before and after layout (SKY130 HD, tt and ss), for all 15 designs. The netlists
  behind both tables passed the exhaustive test. The layouts have 0 DRC, LVS and hold errors, but
  slew violations remain in the slow corner.
- Stage 6 (Rattle proof): not done yet: waiting for a Rattle compiler, which needs about 32 GB
  of memory to build. Pinned commit 3237c1496bb7566637d2bacf51c67d8c984d4e56.
  Extra, done: SymbiYosys proof of the Barrett RTL at all three pipeline depths.
- Stage 7 done. Choice: Barrett with two stages.
- Defaults taken, not confirmed by Hitesh: Montgomery uses two passes in the comparison, with a
  one-pass version as an extra row that returns x / 2^16 mod 3329. Shift and add uses five folds,
  which is only right up to 3328 * 3328. Constant multiplies are recoded as shifts and adds.
