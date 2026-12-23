// The one interface every method uses, so that the comparison is fair.
//
//   x -> [input register] -> core with PIPE - 1 cuts inside -> [output register] -> r
//
// A new x can go in every clock. Its result appears PIPE + 1 clock edges later.
//
// METHOD: 0 plain %, 1 Barrett, 2 Montgomery (two passes), 3 shift and add,
//         4 Montgomery one pass (gives x / 2^16 mod 3329, not x mod 3329)
// PIPE:   1, 2 or 3 stages of logic
module reducer #(
    parameter int METHOD = 1,
    parameter int PIPE   = 1
) (
    input  logic        clk,
    input  logic        rst,        // synchronous, active high
    input  logic        in_valid,
    input  logic [23:0] x,          // 0 to 11,075,584
    output logic        out_valid,
    output logic [11:0] r           // 0 to 3328
);
  logic [23:0] x_q;
  logic [11:0] result;
  logic [PIPE:0] valid;

  // Only the valid bits need a reset. Data is ignored until its valid bit is 1.
  always_ff @(posedge clk) begin
    if (rst) valid <= '0;
    else     valid <= {valid[PIPE-1:0], in_valid};
  end
  assign out_valid = valid[PIPE];

  always_ff @(posedge clk) begin
    x_q <= x;
    r   <= result;
  end

  if (METHOD == 0) begin : g_plain
    core_plain #(.PIPE(PIPE)) core (.clk, .x(x_q), .r(result));
  end else if (METHOD == 1) begin : g_barrett
    core_barrett #(.PIPE(PIPE)) core (.clk, .x(x_q), .r(result));
  end else if (METHOD == 2) begin : g_montgomery
    core_montgomery #(.PIPE(PIPE)) core (.clk, .x(x_q), .r(result));
  end else if (METHOD == 3) begin : g_fold
    core_fold #(.PIPE(PIPE)) core (.clk, .x(x_q), .r(result));
  end else begin : g_mont_onepass
    core_mont_onepass #(.PIPE(PIPE)) core (.clk, .x(x_q), .r(result));
  end
endmodule
