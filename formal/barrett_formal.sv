// Proves that the Barrett RTL returns x mod 3329 for every x from 0 to 3328 * 3328.
//
// The specification is written without copying the design's arithmetic. Any x can be
// written in exactly one way as  x = q * 3329 + rem  with  rem < 3329,  and rem is then
// x mod 3329 by definition. The solver picks q and rem freely, x is built from them, and
// the design has to return rem.
module barrett_formal #(
    parameter int PIPE = 1
) (
    input logic        clk,
    input logic        rst,
    input logic        in_valid,
    input logic [11:0] q,
    input logic [11:0] rem
);
  logic [23:0] x;
  assign x = 24'(q) * 24'd3329 + 24'(rem);

  logic        out_valid;
  logic [11:0] r;
  reducer #(.METHOD(1), .PIPE(PIPE)) dut (.clk, .rst, .in_valid, .x, .out_valid, .r);

  // The right answers, delayed by the same number of clocks as the design.
  logic [11:0] want [PIPE+1];
  logic [PIPE:0] valid = '0;
  always_ff @(posedge clk) begin
    want[0] <= rem;
    for (int i = 1; i <= PIPE; i++) want[i] <= want[i-1];
    valid <= rst ? '0 : {valid[PIPE-1:0], in_valid};
  end

  logic started = 0;
  always_ff @(posedge clk) started <= 1;

  always_comb begin
    if (!started) assume (rst);     // begin with one clock of reset
    assume (rem < 3329);            // rem is a remainder
    assume (x <= 24'd11075584);     // x is a product of two reduced values

    if (started) begin
      assert (out_valid == valid[PIPE]);
      if (out_valid) begin
        assert (r == want[PIPE]);   // the answer is x mod 3329
        assert (r < 3329);
      end
    end
  end

  // Not a proof, a sanity check: the assumptions still allow the interesting cases.
  always_comb begin
    cover (started && out_valid && r == 0 && want[PIPE] == 0);
    cover (started && out_valid && r == 3328);
  end
endmodule
