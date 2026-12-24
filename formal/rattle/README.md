# Barrett reduction proved in Rattle

[Rattle](https://github.com/anthropics/rattle) is a Rust-like language where a function carries a contract and the build fails
unless the contract is proved.

**Proved, for every x below 2^24:** `reduce(x)` returns exactly `x % 3329`. Also that `multiply(a, b)` returns `a * b % 3329` for
every a and b below 3329, and that neither function overflows, panics or runs forever. No axioms are used.

| File | What it is |
|---|---|
| [src/main.rt](src/main.rt) | The code and its contracts. Start at `reduce` |
| [proofs/Lib.antt](proofs/Lib.antt) | One line that picks Rattle's automatic prover. No proof step is written by hand |
| [results/answers.txt](results/answers.txt) | Answers from the verified program |
| [results/broken.txt](results/broken.txt) | The seven planted mistakes, all refused |

## Run it

Needs x86-64 Linux or WSL, [Bazelisk](https://bazel.build/install/bazelisk) installed as `bazel`, and Rattle built from source at commit
`3237c1496bb7566637d2bacf51c67d8c984d4e56`.

    export RATTLE=/path/to/repository/rattle     # the rattle folder inside the Rattle repository
    bash run.sh        # verify everything, then run
    bash break.sh      # plant seven mistakes, all must be refused

Rattle's README asks for 32 GB of memory to build its compiler. It also built on a laptop with 16 GB (WSL with 10 GB
plus swap, two jobs at a time) in 7 h 16 min.

## What you have to trust

Rattle's proof checker, the step that turns source into the form that is proved, and its models of the processor and Linux.
Running out of stack is not ruled out by any Rattle proof.
It is an unmaintained research preview, not security audited, and its authors list known holes. The proof is about this
program, not about `model/src/barrett.rs` or the RTL.
