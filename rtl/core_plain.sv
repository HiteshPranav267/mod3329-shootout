// Method 1: plain %. The synthesis tool decides how to build the divider.
// We cannot put registers inside an operator, so the extra pipeline stages only
// sit after it. They add latency and area but do not shorten the slow path.
module core_plain #(
    parameter int PIPE = 1
) (
    input  logic        clk,
    input  logic [23:0] x,
    output logic [11:0] r
);
  logic [23:0] rem;
  logic [11:0] rem_s2;
  assign rem = x % 24'd3329;

  cut #(.W(12), .ON(PIPE >= 2)) c1 (.clk, .d(rem[11:0]), .q(rem_s2));
  cut #(.W(12), .ON(PIPE >= 3)) c2 (.clk, .d(rem_s2),    .q(r));

  logic unused;
  assign unused = &rem[23:12];  // always zero, a remainder is below 3329
endmodule
