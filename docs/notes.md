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

<details><summary>Check yourself: stage 1</summary>

1. Why can Barrett's quotient be one too small but never too big?
   *5039 is 2^24 / 3329 rounded down, so the estimate can only be low. The total error is below 1.*
2. What does one Montgomery pass return?
   *x / 2^16 mod 3329. A second pass, after multiplying by 1353, takes the factor out.*
3. Why can 2^12 be replaced by 767?
   *4096 − 3329 = 767, so both leave the same remainder.*

</details>

# Stage 2: check every input

Testing a few values can miss a rare mistake. Here x only has 11,075,585 possible values
(0 to 3328 × 3328), so we can try them all.

**What do we compare against?** Comparing `x % 3329` with `x % 3329` proves nothing. Instead a
counter runs next to x: 0, 1, 2, ... 3328, 0, 1, ... Going up by one and wrapping at 3329 is
what "remainder" means, so it is an independent answer.

**Small example, mod 7:**

    x         0 1 2 3 4 5 6 7 8 9
    counter   0 1 2 3 4 5 6 0 1 2

The one-pass Montgomery result is not x mod 3329, so it is checked against its own promise:
result × 2^16 must leave the same remainder as x.

**Run it:** `cargo run --release --bin exhaustive`. Output saved in
[results/stage2_exhaustive.txt](../results/stage2_exhaustive.txt). No wrong answers.

| Method | Inputs needing the final subtraction | Largest value before it |
|---|---|---|
| Barrett | 2,620,383 | 4903 |
| Montgomery, pass 1 | 282,711 | 3497 |
| Montgomery, pass 2 | 116,446 | 3388 |
| Shift and add, six folds | 2,551,044 | 4095 |
| Shift and add, five folds | 5,593,866 | 6396 |

**What it taught us**

- *Five folds are enough.* The hand bound after five folds was 8697, too big for one
  subtraction. The true largest value for ML-KEM products is 6396, which is below 6658. So the
  hardware can drop a whole fold. The price is a smaller input range: the first x that breaks
  five folds is 13,086,299, so this is only safe because x never passes 11,075,584.
- *Barrett needs its correction more often as x grows.* The error is x × 0.716 / 2^24, so it
  grows in a straight line. The bars on the page show it.
- *Wires can be narrower.* The sweep records the largest value on each one. For example the
  Barrett product needs 36 bits, not the 37 that a full 24-bit x would need.

**Rust used here:** `thread::scope` starts four threads and waits for them all. In C++ you
would call `join()` on each `std::thread` yourself. `match` on an `enum` must cover every
case or it does not compile.

<details><summary>Check yourself: stage 2</summary>

1. Why use a counter as the expected answer instead of `x % 3329`?
   *Otherwise the plain % method would be compared with itself.*
2. Why is five folds safe here but not for every 24-bit number?
   *The largest value after five folds is 6396 for x up to 11,075,584, but from 13,086,299 it
   can reach 6658 or more, where one subtraction is not enough.*
3. What does the exhaustive Rust test say about the hardware?
   *Nothing yet. The RTL needs its own check, which is stage 4.*

</details>

# Stage 3: the SystemVerilog

## One interface for all

    x -> [input register] -> logic, with PIPE - 1 cuts inside -> [output register] -> r

[rtl/reducer.sv](../rtl/reducer.sv) holds the registers at both ends and the valid bits, so
they are identical for every design. Only the core in the middle changes. A new x can go in every clock and
its answer appears PIPE + 1 clock edges later.

## What a pipeline cut does

A clock period has to be longer than the slowest path between two registers. Put a register
in the middle of that path and each half is shorter, so the clock can run faster. The answer
takes one more clock to come out, but a new one still comes out every clock.

**Small example.** Barrett with PIPE = 3, as recorded from the RTL:

| Clock | Input register | Cut 1: quotient | Cut 2: before correction | Output |
|---|---|---|---|---|
| 1 | 5,000,000 | | | |
| 2 | 11,075,583 | 1501 | | |
| 3 | 1,000,000 | 3326 | 3171 | |
| 4 | (gap) | 300 | 3329 | 3171 |

5,000,000 moves one column right each clock while the next inputs follow behind it.

`cut.sv` is either a register or a plain wire, chosen by a parameter, so one file covers all
three pipeline options.

## Things hardware can do that the Rust model did not

- **Barrett, 13-bit subtraction.** x − quotient × 3329 is always below 6658, which fits in 13
  bits. Subtraction never sends anything from high bits to low bits, so the low 13 bits of
  each side are enough. Same idea in decimal: to get 5234 − 5228 when you know the answer is
  a single digit, 14 − 8 = 6 is all you need.
- **Montgomery, do not add what is always zero.** The low 16 bits of the sum are always 0, so
  only their carry matters. The carry is 1 unless both halves were already 0.
  Decimal: 23 + 7 = 30. Knowing the last digit becomes 0, just add the carry to the 2.
- **Montgomery, no correction after pass 1.** Its result is at most 3497 without one, and pass
  2 accepts far larger inputs than 3497 × 1353.
- **Shift and add, five folds, not six.** From stage 2.
- **Constant multiplies, fewer copies.** Multiplying by a constant is adding shifted copies, one
  per 1 bit. In decimal, 7 × 99 is easier as 7 × 100 − 7 than as nine 7s and nine 70s. The same
  trick here: 5039 has nine 1 bits, but 4096 + 1024 − 64 − 16 − 1 is only five copies.

  | Constant | Copies as plain binary | With subtraction |
  |---|---|---|
  | 5039 | 9 | 5 |
  | 3327 | 10 | 4 (4096 − 512 − 256 − 1) |
  | 3329 | 4 | 4, no gain |
  | 1353 | 5 | 5, no gain |

  The first version of this RTL used a plain `*`. That was unfair: shift-and-add had been
  tuned by hand and the others had not. Yosys does not do this rewrite by itself. Defining
  `PLAIN_MUL` brings the `*` back, so stage 5 can measure the difference. Both pass the
  exhaustive test. See [rtl/mul_const.sv](../rtl/mul_const.sv).

## A fairness problem with plain %

`%` is one operator, so there is nowhere inside it to put a register. The PIPE = 2 and 3
versions only have extra registers after it. That is what you get if you write `%` and leave
the rest to a tool that does not move registers.

<details><summary>Check yourself: stage 3</summary>

1. What gets better and what gets worse when a cut is added?
   *The clock can be faster. The answer arrives one clock later and there are more flip-flops.
   One answer per clock stays the same.*
2. Why is there no reset on the data registers?
   *The valid bits are reset, and data is ignored until its valid bit is 1.*
3. Why do 13 bits suffice for Barrett's subtraction although x has 24?
   *The result is known to be below 2^13, and low bits of a subtraction do not depend on
   high bits.*

</details>

# Stage 4: check every input in the RTL

The Rust test says nothing about the SystemVerilog, so the hardware gets its own check.
All 15 designs (five methods, three pipeline depths) sit side by side in
[tb/all_reducers.sv](../tb/all_reducers.sv) and see the same x on the same clock. Verilator
turns them into C++, and [tb/tb_main.cpp](../tb/tb_main.cpp) feeds every x from 0 to 11,075,584.

**What is checked, on every clock:** the valid bit is exactly right (this checks the latency
too), r is below 3329, and r is the answer for the x that went in PIPE + 1 clock edges ago.

**Small example** of the bookkeeping, for PIPE = 1:

    clock     1     2     3
    x in      7     8     9
    past[1]   -     7     8      <- the answer coming out now must belong to this x

Run `sh tb/run_all.sh`. Result: 0 wrong, [full output](../results/stage4_exhaustive.txt).
It also runs 4 million random clocks with gaps and resets, because the sweep has neither.

**Can the test fail?** `sh tb/mutants.sh` puts five bugs in copies of the RTL, one at a time.
All five are caught, [full output](../results/stage4_mutants.txt).

| Bug | Wrong results, over all 15 designs |
|---|---|
| Barrett constant 5038 instead of 5039 | 259,806 |
| Montgomery drops the carry | 66,452,997 |
| Montgomery always adds the carry | 1,020 (170 inputs × 6 Montgomery designs) |
| Fold 3 one bit too narrow | 4,206,996 |
| Valid bit one clock early | 30 |

The third bug only shows when the low 16 bits of x are all zero. That is 170 inputs out of
11 million. A few hundred random tests would probably miss it.

<details><summary>Check yourself: stage 4</summary>

1. Why check the valid bit even when it should be 0?
   *A result marked valid at the wrong time is as harmful as a wrong result.*
2. Why add random runs when every x is already covered?
   *Every value is covered, but not gaps between inputs or a reset in the middle.*
3. What do the mutants tell you?
   *That the testbench is able to notice bugs, not that the design has none.*

</details>

# Stage 5: area and speed on SKY130

## What the two tools do

- **Yosys** (synthesis) turns the SystemVerilog into real SKY130 cells: NAND gates, adders,
  flip-flops. Adding up their sizes gives the area.
- **OpenSTA** (static timing analysis) adds up the delay along every path from one flip-flop to
  the next, with no simulation. The slowest path decides the shortest clock period.

**Worked example, from the fastest 3-stage Barrett**
([full report](../results/stage5_reports/fast_m1_p3_t1000.tt.rpt)):

    clock edge to flip-flop output      0.40 ns
    24 gates                            2.26 ns
    setup time of the next flip-flop    0.11 ns
    shortest period                     2.77 ns  ->  1000 / 2.77 = 361 MHz

The report itself says "slack −1.77, VIOLATED", because the target was 1 ns. The shortest
period is the target minus the slack: 1.00 − (−1.77) = 2.77.

## How the comparison was made

Same library, same scripts, same constraints for all 15 designs. Each one was synthesized with
two recipes (one for speed, one for area) at 12 clock targets from 1 to 20 ns, and every netlist
was timed. That gives 24 netlists per design to choose from.

- Library: SKY130 HD, version 8afc8346. Tools: Yosys 0.62, OpenSTA 2.7.0, LibreLane 3.0.19 image.
- **tt** is a typical chip at 25 °C and 1.80 V. **ss** is a slow chip at 100 °C and 1.60 V. A real
  product has to meet its clock in the slow case, and it is about half as fast.
- These first numbers are **post-synthesis**. Wires have no delay yet and the clock is ideal.

Run `sh syn/run.sh`, then `cargo run --bin table` in `model/`. The full results are in
[stage5_table.md](../results/stage5_table.md) and [stage5_sweep.csv](../results/stage5_sweep.csv).

## Were the gates still right?

The synthesized gates are a new circuit, so the 30 netlists behind the table (fastest and
smallest of each design) went through the exhaustive test again. 0 wrong,
[output](../results/stage5_netlist_check.txt).

## What it shows

- **Barrett is the fastest and usually the smallest** of the four that return x mod 3329. The
  others need a longer chain of additions, one after another.
- **Plain % does not get faster with more stages** (91, 91, 90 MHz) but does get bigger. The extra
  registers cannot go inside the divider. It is the smallest only if about 50 MHz is enough.
- **Shift and add loses**, although it has no multiplier. Each fold needs the finished result of
  the one before, so there are five full additions in a row, with a carry in each.
- **One Montgomery pass is smaller than Barrett**, about 23% at 200 MHz, but gives x / 2^16. Two passes, to
  get plain x mod 3329, cost the most area of all.
- **Recoding constants matters more than expected.** Writing 5039 as five shifted copies instead
  of using `*` made Barrett 35 to 39% smaller and 22 to 35% faster.

## After layout

Synthesis picks the gates. **Layout** puts them on the chip: place the cells, build the clock
tree, route the wires, then measure timing again with the real wires. LibreLane does this and
also checks two things: **DRC** (does the drawing follow the factory's rules?) and **LVS** (does
the drawing match the netlist?).

LibreLane was given the fastest netlist of each design from the sweep, not the RTL. Its own
synthesis made a Barrett of 9072 µm² where the sweep's was 5509, so the layouts would have described
different gates from the ones tested. The clock target was 1.1 times the synthesized period.

**Worked example,** two-stage Barrett: the target was 3.3 ns and the slack −0.20 ns, so the
shortest period is 3.3 + 0.20 = 3.50 ns, or 286 MHz. Before layout it was 335 MHz. Three things
cost the difference: wires, the clock not arriving everywhere at once, and the safety margin
LibreLane adds (0.25 ns plus 5%).

Every design lost between 11 and 21% of its speed. Ranked by best speed, the methods stay in the
same order. Full table with
all violations: [stage5_layout.md](../results/stage5_layout.md).

LVS shows the drawing matches the netlist, not that the netlist is right. Layout adds buffers
and a clock tree, so all 15 final netlists went through every input again. 0 wrong,
[output](../results/stage5_layout_netlist_check.txt).

## Two mistakes worth remembering

- The first sweep gave the same area for every clock target. Yosys only fills in the target when
  the recipe is passed inline, not when it is in a file, so the target did nothing. The clue was
  two columns of the table being identical. The table tool now refuses such data.
- The default recipe made Barrett look 40% slower than it needs to be. A comparison also depends
  on the tool being used well.

<details><summary>Check yourself: stage 5</summary>

1. The report says the slack is −1.77 ns with a 1 ns target. How fast can the design run?
   *Its shortest period is 1 + 1.77 = 2.77 ns, so 361 MHz.*
2. Why does plain % not speed up with three stages?
   *All of the divider still sits between two registers. The added registers come after it.*
3. Why are the ss numbers about half the tt ones?
   *Slow transistors, low voltage and high temperature all add gate delay. The netlist is
   the same.*

</details>

# Stage 6: two proofs of Barrett

## The Rattle proof: Barrett is right for every 24-bit x

**A contract** is a promise written next to the function. `requires` is what the caller must
make sure of, `ensures` is what the function gives back:

    requires { x < 2 ^ 24 }
    ensures  { result ≡ x % 3329 }

In C++ these would be comments or asserts, checked for the one x you happen to run. In Rattle the
program does not build until the promise is proved for every x.

**The argument by hand,** with mod 7, two decimal digits and x below 100:

    100 = 14 × 7 + 2           so 14 is slightly low, and the leftover is 2
    x × 14 = q × 100 + low     q is the estimate, low is the two dropped digits

    multiply the second line by 7, and use 14 × 7 = 98:
    x × 98 = q × 700 + 7 × low
    rest = x − 7 × q = (2 × x + 7 × low) / 100

    2 × x is below 200 and 7 × low is below 700, so rest is below 9.

A rest below 14 needs at most one subtraction of 7. The real numbers work the same way:

    2^24 = 5039 × 3329 + 2385
    rest = (2385 × x + 3329 × low) / 2^24,  below 2385 + 3329 = 5714, which is below 6658

So rest is never negative, one subtraction of 3329 is enough, and the result is below 3329. Taking
away multiples of 3329 does not change the remainder, so it must be x % 3329.

**Who does the proof?** Rattle's automatic prover finds the steps, and a separate checker checks them.
I wrote the code and the contract, and no proof steps. The text above is my explanation of why it is true, not a
print-out of what the prover did.

**It can fail.** `formal/rattle/break.sh` plants seven mistakes, and Rattle refuses all of them.
A refusal alone could mean the prover gave up, so each mistake was also run in Rust to find an
x where it is really wrong:

| Mistake | First x with a wrong answer |
|---|---|
| 5038 instead of 5039 | 9,777,273 |
| 5040 instead of 5039 | 19,973 |
| shift by 23 | 1,665 |
| `>` instead of `>=` | 3,329 |
| no correction | 3,329 |
| product kept in 32 bits | 852,346 |
| claim made for every 32-bit x | 23,419,515 |

5038 is the interesting one. It is right for the first 9.7 million inputs.

**What it does not prove.** The Rattle program is a port of `model/src/barrett.rs`, a separate file.
`model/tests/rattle.rs` links them by testing: the verified program runs all 16,777,216 inputs and
prints one fingerprint of its answers, and the Rust model has to arrive at the same number. The proof
says nothing about the SystemVerilog. That is the next section.

## The proof about the circuit, with SymbiYosys

This is an extra, and a different thing. It is a proof about the SystemVerilog, made by a
solver (Bitwuzla). It is not a Rattle proof and says nothing about the Rust or the Rattle program.

**Testing and proving.** A test runs the design on real values. A solver treats the inputs as
unknowns and searches for any value that breaks the rule. If it can show there is none, the
rule holds for all of them.

**Saying what "x mod 3329" means without copying the design.** Every x can be written in
exactly one way as

    x = q × 3329 + rem,   with rem from 0 to 3328

and rem is then the remainder by definition. So the solver picks q and rem, x is built from
them, and the design must return rem. Small example mod 7: 50 = 7 × 7 + 1, so the design must
return 1. No `%` and no 5039 appears in the specification.

**What is assumed:** rem < 3329, x ≤ 11,075,584, and one clock of reset at the start.

**What is proved,** for one, two and three pipeline stages: out_valid is right on every
clock, and when it is 1, r equals rem and is below 3329.

**Why it covers all time, not just a few clocks.** k-induction has two parts. The base case
checks the first 6 clocks after reset. The induction step says: if the rules held for any 6
clocks in a row, they hold on the next one. Together they reach every clock, like dominoes.

**Two sanity checks**
- *Cover:* the solver was asked to reach r = 0 and r = 3328 and did. So the assumptions did not
  quietly rule everything out.
- *Broken design:* with 5038 instead of 5039 the same proof fails, on the line that says r is
  the remainder.

Run `sh formal/run_all.sh`, [output](../results/stage6_formal.txt).

| | Exhaustive test | Proof |
|---|---|---|
| Inputs covered | every x | every x |
| Order, gaps, resets | increasing order, plus random runs | every possible order, gap and reset |
| Designs | all 15 | the three Barrett ones |

<details><summary>Check yourself: stage 6</summary>

1. Why not write the rule as `r == x % 3329`?
   *It would be correct too, but the solver would then have to reason about a divider. With
   q and rem there is only a multiplication, and the rule is the definition itself.*
2. What would happen if the assumptions contradicted each other?
   *Everything would pass, since there would be no inputs left to fail. The cover checks
   guard against that.*
3. Every x was already tested. What does the proof add?
   *All sequences: any order of inputs, with gaps and resets anywhere.*

4. Rattle proved `reduce`. Why does `multiply` need its own `requires`?
   *`reduce` only promises something for x below 2^24. With a and b below 3329, a × b is at most
   11,075,584, so the promise applies, and the product also fits in 32 bits.*
5. Both proofs are done. May I say "the Rust model is proved"?
   *No. The Rattle program is proved and so is the circuit. The Rust model is tested on every input.*

</details>
