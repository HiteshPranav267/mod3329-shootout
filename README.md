# mod3329-shootout

![The four methods worked side by side for x = 11,075,583](docs/screenshot.png)

Four ways to compute x mod 3329 in hardware, compared on equal terms. 3329 is the prime used by
ML-KEM (FIPS 203), the post-quantum key exchange standard, and every multiplication in it ends
with this remainder.

**[Try it in your browser](https://hiteshpranav267.github.io/mod3329-shootout/)**: change x and follow each method line by line.

**Result: I would build Barrett with two pipeline stages.** After place and route in SKY130 it
runs at 286 MHz in typical conditions, faster than every other method, and before layout it is
the smallest correct design at 200 MHz.

## Results

SKY130 HD, same settings for every design. "Typical" is tt, 25 °C, 1.80 V. "Slow" is ss, 100 °C,
1.60 V.

| Method | Stages | After layout, typical (MHz) | After layout, slow (MHz) | Cell area after layout (µm²) | Smallest area reaching 200 MHz, before layout, typical (µm²) |
|---|---|---|---|---|---|
| Plain `%` | 1 / 2 / 3 | 80 / 81 / 79 | 42 / 43 / 41 | 6753 / 7476 / 7875 | too slow |
| **Barrett** | 1 / 2 / 3 | 190 / **286** / 292 | 99 / **152** / 156 | 7705 / 8516 / 8705 | 5211 / **4242** / 4533 |
| Montgomery, two passes | 1 / 2 / 3 | 100 / 152 / 210 | 51 / 80 / 111 | 10384 / 11036 / 11972 | too slow / too slow / 7833 |
| Shift and add | 1 / 2 / 3 | 89 / 146 / 198 | 47 / 77 / 107 | 9121 / 9205 / 9261 | too slow / too slow / 6165 |
| Montgomery, one pass * | 1 / 2 / 3 | 182 / 223 / 256 | 97 / 118 / 136 | 5564 / 6197 / 6279 | 3252 / 3845 / 3541 |

\* Returns x / 2^16 mod 3329, not x mod 3329, so it does a smaller job.

- A design takes a new x every clock, and its answer appears one clock after the last stage.
- The layouts are of each design's *fastest* netlist, pushed to its speed limit. Their areas
  include buffers and tap cells, so they are not the smallest possible.
- All 15 layouts have 0 DRC, 0 LVS and 0 hold errors. All of them have transitions slower than the
  library allows in the slow corner (up to 32 per design), except one-pass Montgomery with three
  stages. Shift and add with one stage also has 4 in typical conditions and one overloaded output. These would need
  fixing before a tape-out.

Full tables: [after layout](results/stage5_layout.md) · [before layout](results/stage5_table.md) ·
[every synthesis run](results/stage5_sweep.csv) · [raw reports](results/stage5_reports)

## Which one, and why

![Smallest area of each method against the clock speed needed, before layout](docs/compare.png)

- **Barrett, two stages.** The third stage gains 2% speed after layout for 2% more area and one more clock
  of waiting, so it is not worth it.
- **Plain `%`** is smaller only if about 50 MHz is enough. More stages do not help, because the
  registers cannot go inside the divider.
- **One Montgomery pass** is 23% smaller than Barrett at 200 MHz before layout. It is the better
  pick if the whole design keeps its numbers multiplied by 2^16, so the leftover factor cancels.
- **Shift and add** has no multiplier but still loses. Its five folds each wait for the one before.

<img src="docs/layout_barrett.png" alt="Finished layout of the two-stage Barrett design" width="420">

The two-stage Barrett after place and route, 122 × 132 µm.

## Run it

Page and model: Rust with the WebAssembly target (`rustup target add wasm32-unknown-unknown`).

    cd model
    cargo test
    cargo run --release --bin exhaustive    # every input, all methods
    cargo run --bin build_ui                # then open ui/index.html

Hardware, from the project folder. The first three need Verilator, SymbiYosys and Bitwuzla
(all in OSS CAD Suite), the fourth needs Rattle, the last two need Docker and SKY130.

    sh tb/run_all.sh         # every input through the RTL
    sh tb/mutants.sh         # five deliberate bugs, all must be caught
    sh formal/run_all.sh     # proof of the Barrett RTL
    RATTLE=/path/to/rattle/rattle bash formal/rattle/run.sh     # the Rattle proof, see formal/rattle/README.md
    sh syn/run.sh            # synthesis and timing, then: cd model && cargo run --bin table
    bash syn/layout/run.sh "1 2 3" "0 1 2 3 4"     # about 70 minutes, then: cargo run --bin layout_table

## Proved and tested

| Claim | How | Covers |
|---|---|---|
| Barrett RTL returns x mod 3329 | **Proved** by a solver (SymbiYosys, Bitwuzla, k-induction) | every x up to 3328 × 3328, in any order, with any gaps and resets, for all three pipeline depths |
| `reduce`, in a small Barrett program in [formal/rattle](formal/rattle), returns exactly x mod 3329 | **Proved** in [Rattle](https://github.com/anthropics/rattle), commit `3237c1496bb7566637d2bacf51c67d8c984d4e56` | every x below 2^24. `reduce` also never overflows, never panics and always finishes |
| All Rust methods are right | **Exhaustively tested** | all 11,075,585 values of x |
| All 15 RTL designs are right | **Exhaustively tested** in Verilator | all 11,075,585 values of x, in increasing order |
| The synthesized gates are right | **Exhaustively tested** in Verilator | same, for the fastest and smallest netlist of each design, and for all 15 netlists after layout |
| Gaps and resets, all 15 designs | **Randomly tested** | 4 million clocks |

These are two separate proofs. The solver one is about the SystemVerilog. The Rattle one is about its own
program, a port of the Rust Barrett code and not the same file. The two were compared by testing: a 64-bit fingerprint
of the answers for all 16,777,216 values of x comes out the same (`cargo test --release --test rattle`).

Both can fail. Rattle refuses all [seven planted mistakes](formal/rattle/results/broken.txt), including `>` in place of
`>=`. The solver refuses 5038 in place of 5039, which is right for the first 9.7 million inputs. Logs are in [results](results).

## What I learned

[docs/notes.md](docs/notes.md) has the maths by hand and check questions for each stage. The short version:

- Testing every input found that shift-and-add needs five folds, not the six my hand bound asked for.
- One bug in the mutant test is wrong for only 170 of 11 million inputs. Random tests could miss it.
- Writing 5039 as 4096 + 1024 − 64 − 16 − 1 made Barrett about 35% smaller than using `*`.
- Synthesis settings can decide the winner. A table with two identical columns was the clue that
  my clock target was being ignored.

## Known limits

- Layout was run once per design, with one floorplan setting. Slow-corner slew violations remain.
- Post-layout speeds include a 0.25 ns clock margin and a 5% derate. The pre-layout ones do not.
- Inputs above 11,075,584 are out of range. Shift and add gives wrong answers from 13,086,299.
- The pipeline cuts were placed by hand and are not perfectly balanced.
- Rattle is an unmaintained research preview with known holes. Its proof trusts Rattle's proof checker and front end.
- Educational only. Not for real security, and side channels were not studied.
