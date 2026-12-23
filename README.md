# mod3329-shootout

![The four methods worked side by side for x = 11,075,583](docs/screenshot.png)

Four ways to compute x mod 3329 in hardware, compared on equal terms. 3329 is the prime used by
ML-KEM (FIPS 203), the post-quantum key exchange standard, and every multiplication in it ends
with this remainder.

**Result: I would build Barrett with two pipeline stages.** In SKY130 synthesis it is the
smallest correct design at 200 MHz (4242 µm²).

## Results

SKY130 HD, after synthesis and before layout. Each design had the same scripts, two recipes and
12 clock targets. Speeds are for a typical chip (tt, 25 °C, 1.80 V). In the slow corner
(ss, 100 °C, 1.60 V) they are about half.

| Method | Best clock at 1 / 2 / 3 stages (MHz) | Smallest area at 1 / 2 / 3 stages (µm²) | Smallest area reaching 200 MHz (µm²) |
|---|---|---|---|
| Plain `%` | 91 / 91 / 90 | 3163 / 3506 / 3671 | too slow |
| **Barrett** | 226 / 335 / 361 | 3652 / 4242 / 4533 | **4242**, 2 stages |
| Montgomery, two passes | 120 / 185 / 251 | 5530 / 5837 / 6381 | 7833, 3 stages |
| Shift and add | 103 / 169 / 234 | 4243 / 4661 / 5080 | 6165, 3 stages |
| Montgomery, one pass * | 227 / 280 / 323 | 2658 / 3204 / 3541 | 3252, 1 stage |

\* Returns x / 2^16 mod 3329, not x mod 3329, so it does a smaller job.

A design takes a new x every clock, and its answer appears one clock after the last stage.
[Full table with both corners](results/stage5_table.md) ·
[every synthesis run](results/stage5_sweep.csv) · [raw reports](results/stage5_reports)

## Which one, and why

![Smallest area of each method against the clock speed needed](docs/compare.png)

- **Barrett, two stages.** Smallest at 200 MHz, and it can be pushed to 335 MHz. The third stage
  adds only 8% more speed.
- **Plain `%`** is smaller only if about 50 MHz is enough. More stages do not help, because the
  registers cannot go inside the divider.
- **One Montgomery pass** is 23% smaller than Barrett at 200 MHz. It is the better pick if the
  whole design keeps its numbers multiplied by 2^16, so the leftover factor cancels.
- **Shift and add** has no multiplier but still loses. Its five folds each wait for the one before.

## Run it

Page and model: Rust with the WebAssembly target (`rustup target add wasm32-unknown-unknown`).

    cd model
    cargo test
    cargo run --release --bin exhaustive    # every input, all methods
    cargo run --bin build_ui                # then open ui/index.html

Hardware, from the project folder. The first three need Verilator, SymbiYosys and Bitwuzla
(all in OSS CAD Suite), the last needs Docker and SKY130.

    sh tb/run_all.sh         # every input through the RTL
    sh tb/mutants.sh         # five deliberate bugs, all must be caught
    sh formal/run_all.sh     # proof of the Barrett RTL
    sh syn/run.sh            # synthesis and timing, then: cd model && cargo run --bin table

## Proved, tested, and not done

| Claim | How | Covers |
|---|---|---|
| Barrett RTL returns x mod 3329 | **Proved** by a solver (SymbiYosys, Bitwuzla, k-induction) | every x up to 3328 × 3328, in any order, with any gaps and resets, for all three pipeline depths |
| All Rust methods are right | **Exhaustively tested** | all 11,075,585 values of x |
| All 15 RTL designs are right | **Exhaustively tested** in Verilator | all 11,075,585 values of x, in increasing order |
| The synthesized gates are right | **Exhaustively tested** in Verilator | same, for the fastest and smallest netlist of each design |
| Gaps and resets, all 15 designs | **Randomly tested** | 4 million clocks |
| A Rattle proof of Barrett | **Not done yet** | waiting for a Rattle compiler, which needs about 32 GB of memory to build. Pinned to commit `3237c1496bb7566637d2bacf51c67d8c984d4e56` |

The solver proof is about the SystemVerilog. It is not a Rattle proof and says nothing about the
Rust code. Logs are in [results](results).

## What I learned

[docs/notes.md](docs/notes.md) has the maths by hand and check questions for each stage. The short version:

- Testing every input found that shift-and-add needs five folds, not the six my hand bound asked for.
- One bug in the mutant test is wrong for only 170 of 11 million inputs. Random tests could miss it.
- Writing 5039 as 4096 + 1024 − 64 − 16 − 1 made Barrett about 35% smaller than using `*`.
- Synthesis settings can decide the winner. A table with two identical columns was the clue that
  my clock target was being ignored.

## Known limits

- Synthesis numbers only. Real wires and a real clock tree will make every design slower.
- Inputs above 11,075,584 are out of range. Shift and add gives wrong answers from 13,086,299.
- The pipeline cuts were placed by hand and are not perfectly balanced.
- Educational only. Not for real security, and side channels were not studied.
