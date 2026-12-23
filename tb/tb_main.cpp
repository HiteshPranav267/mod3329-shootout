// Stage 4 testbench. Two modes:
//   sim range FROM TO    every x with FROM <= x < TO, one per clock
//   sim random SEED N    N clocks of random x, random gaps and random resets
//
// After every clock it checks, for all 15 designs, that out_valid is exactly right and,
// when it is 1, that r is the answer for the x that went in PIPE + 1 clock edges earlier.
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <random>
#include "Vall_reducers.h"
#include "verilated.h"

constexpr uint32_t Q = 3329, MAX_X = 3328 * 3328;
const char* NAMES[] = {"plain", "barrett", "montgomery", "fold", "mont_onepass"};

struct Input { bool valid; uint32_t x; uint32_t remainder; };

Vall_reducers* dut;
Input past[4] = {};          // past[0] = this clock, past[p] = p clocks ago
uint64_t checked[15] = {}, wrong = 0;

void clock_once(bool rst, Input in) {
    dut->rst = rst;
    dut->in_valid = in.valid;
    dut->x = in.x;
    dut->clk = 0; dut->eval();
    dut->clk = 1; dut->eval();

    for (int i = 3; i > 0; i--) past[i] = past[i - 1];
    past[0] = in;
    if (rst) for (auto& p : past) p.valid = false;

    for (int i = 0; i < 15; i++) {
        const int method = i / 3, pipe = i % 3 + 1;
        const Input& want = past[pipe];
        const bool got_valid = (dut->out_valid >> i) & 1;
        const uint32_t r = dut->r[i];
        bool ok = got_valid == want.valid;
        if (want.valid) {
            // One Montgomery pass gives x / 2^16, so multiply it back before comparing.
            const uint32_t value = method == 4 ? (uint64_t(r) << 16) % Q : r;
            ok = ok && r < Q && value == want.remainder;
            checked[i]++;
        }
        if (!ok && ++wrong <= 5)
            printf("WRONG %s pipe %d: x = %u, valid %d (want %d), r = %u, want remainder %u\n",
                   NAMES[method], pipe, want.x, got_valid, want.valid, r, want.remainder);
    }
}

int main(int argc, char** argv) {
    if (argc != 4) { puts("usage: sim range FROM TO | sim random SEED N"); return 2; }
    dut = new Vall_reducers;
    for (int i = 0; i < 4; i++) clock_once(true, {false, 0, 0});

    const uint32_t a = strtoul(argv[2], nullptr, 10), b = strtoul(argv[3], nullptr, 10);
    if (!strcmp(argv[1], "range")) {
        // The expected remainder is a counter that wraps at 3329, not C++'s % on every x.
        uint32_t remainder = a % Q;
        for (uint32_t x = a; x < b; x++) {
            clock_once(false, {true, x, remainder});
            remainder = remainder == Q - 1 ? 0 : remainder + 1;
        }
    } else {
        std::mt19937 rng(a);
        for (uint32_t i = 0; i < b; i++) {
            const uint32_t x = rng() % (MAX_X + 1);
            clock_once(rng() % 200 == 0, {rng() % 3 != 0, x, x % Q});
        }
    }
    for (int i = 0; i < 4; i++) clock_once(false, {false, 0, 0});  // let the last ones out

    printf("%s %u %u: wrong %llu, checked per design", argv[1], a, b, (unsigned long long)wrong);
    for (auto c : checked) printf(" %llu", (unsigned long long)c);
    puts("");
    delete dut;
    return wrong != 0;
}
