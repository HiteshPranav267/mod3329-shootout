# mod3329-shootout

![The four methods worked side by side for x = 11,075,583](docs/screenshot.png)

Four ways to compute x mod 3329, the prime used by ML-KEM (FIPS 203), worked side by side
so they can be compared fairly in hardware later. So far: the Rust model and an interactive page.

## Run it

Needs Rust and its WebAssembly target (`rustup target add wasm32-unknown-unknown`).

    cd model
    cargo test
    cargo run --bin build_ui

Then open `ui/index.html` in a browser. Type x, drag the slider or flip its bits.

## The methods

| Method | Idea | Input range | Final correction |
|---|---|---|---|
| Plain `%` | divide | any | none |
| Barrett | multiply by 5039, drop 24 bits | below 2^24 | at most one |
| Montgomery | clear the low 16 bits, drop them, twice | each pass: below 3329 × 2^16 | at most one per pass |
| Shift and add | 2^12 leaves remainder 767, fold six times | below 2^24 | at most one |

[docs/notes.md](docs/notes.md) derives every constant and works each method by hand.

## What has been checked

- **Proved by machine:** nothing yet. The notes argue the size limits by hand.
- **Exhaustively tested:** nothing yet. That is stage 2.
- **Randomly tested:** nothing.
- **Tested on chosen inputs:** 16 values of x (edges, neighbours of multiples of 3329, worked
  examples) through all four methods, plus the hand-worked intermediate values.

## Known limits

- No RTL yet, so there are no area or speed numbers.
- Montgomery uses two passes to give the same output as the others. Real designs usually need one.
- Educational only. Not for real security, and no claim about timing side channels.
