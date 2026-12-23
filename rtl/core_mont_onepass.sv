// Extra row: ONE Montgomery pass. The output is x / 2^16 mod 3329, NOT x mod 3329.
// Useful when the rest of the design keeps its values multiplied by 2^16.
module core_mont_onepass #(
    parameter int PIPE = 1
) (
    input  logic        clk,
    input  logic [23:0] x,
    output logic [11:0] r
);
  logic [15:0] m, m_q;
  logic [ 7:0] high_q;
  logic        nonzero_q;
  mont_m u_m (.low(x[15:0]), .m);

  cut #(.W(25), .ON(PIPE >= 2)) c1 (
      .clk, .d({m, x[23:16], |x[15:0]}), .q({m_q, high_q, nonzero_q}));

  logic [11:0] y, y_q;
  mont_add u_add (.high(high_q), .low_nonzero(nonzero_q), .m(m_q), .y);

  cut #(.W(12), .ON(PIPE >= 3)) c2 (.clk, .d(y), .q(y_q));

  correct u_correct (.v({1'b0, y_q}), .r);
endmodule
