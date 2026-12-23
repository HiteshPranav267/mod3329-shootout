// Every method at every pipeline option, all fed the same input in the same clock.
// Result number i is METHOD = i / 3, PIPE = i % 3 + 1.
module all_reducers (
    input  logic        clk,
    input  logic        rst,
    input  logic        in_valid,
    input  logic [23:0] x,
    output logic [14:0] out_valid,
    output logic [11:0] r[15]
);
  for (genvar i = 0; i < 15; i++) begin : g_dut
    reducer #(.METHOD(i / 3), .PIPE(i % 3 + 1)) dut (
        .clk, .rst, .in_valid, .x, .out_valid(out_valid[i]), .r(r[i]));
  end
endmodule
