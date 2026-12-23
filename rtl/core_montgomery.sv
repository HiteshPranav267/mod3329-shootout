// Method 3: Montgomery, two passes, so the output is x mod 3329 like the others.
// Pass 1 gives x / 2^16. Multiplying by 1353 = 2^32 mod 3329 and doing pass 2 cancels it.
//
// Pass 1 has no final subtraction. Its result is at most 3497 without one, and pass 2
// accepts anything below 3329 * 2^16, so correcting once at the end is enough.
module core_montgomery #(
    parameter int PIPE = 1
) (
    input  logic        clk,
    input  logic [23:0] x,
    output logic [11:0] r
);
  // Pass 1
  logic [15:0] m1;
  logic [11:0] y1, y1_q;
  mont_m   u_m1   (.low(x[15:0]), .m(m1));
  mont_add u_add1 (.high(x[23:16]), .low_nonzero(|x[15:0]), .m(m1), .y(y1));

  cut #(.W(12), .ON(PIPE >= 2)) c1 (.clk, .d(y1), .q(y1_q));

  // Cancel the extra factor. At most 3497 * 1353 = 4,731,441, 23 bits.
  logic [22:0] scaled;
  mul_const #(.C(1353), .IN(12), .OUT(23)) u_1353 (.a(y1_q), .p(scaled));

  // Pass 2
  logic [15:0] m2, m2_q;
  logic [ 6:0] high_q;
  logic        nonzero_q;
  mont_m u_m2 (.low(scaled[15:0]), .m(m2));

  cut #(.W(24), .ON(PIPE >= 3)) c2 (
      .clk, .d({m2, scaled[22:16], |scaled[15:0]}), .q({m2_q, high_q, nonzero_q}));

  logic [11:0] y2;
  mont_add u_add2 (.high({1'b0, high_q}), .low_nonzero(nonzero_q), .m(m2_q), .y(y2));
  correct u_correct (.v({1'b0, y2}), .r);
endmodule
