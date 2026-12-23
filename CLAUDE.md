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
Stage 1 done (23 Dec 2026): Rust model of all four methods in `model/`, hand-worked maths in
`docs/notes.md`, interactive page in `ui/`. Tested on chosen inputs only, not exhaustively.
Next: stage 2, exhaustive check of every input in Rust.
