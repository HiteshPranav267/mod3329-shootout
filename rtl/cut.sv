// A place where a design may be cut into pipeline stages.
// ON = 1: a register. ON = 0: just a wire.
module cut #(
    parameter int W  = 1,
    parameter bit ON = 0
) (
    input  logic         clk,
    input  logic [W-1:0] d,
    output logic [W-1:0] q
);
  if (ON) begin : g_reg
    always_ff @(posedge clk) q <= d;
  end else begin : g_wire
    logic unused_clk;
    assign unused_clk = clk;
    assign q = d;
  end
endmodule
