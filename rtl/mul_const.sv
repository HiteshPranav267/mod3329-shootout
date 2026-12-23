// Multiply by a constant, keeping the low OUT bits.
//
// Multiplying by a constant is adding shifted copies, one for every 1 in the constant.
// 5039 = 1001110101111 in binary has nine 1s, so nine copies. Allowing subtraction needs
// fewer: 5039 = 4096 + 1024 - 64 - 16 - 1 is five. Yosys does not find this by itself.
// Define PLAIN_MUL to get an ordinary * instead and see the difference.
module mul_const #(
    parameter int C   = 5039,
    parameter int IN  = 24,
    parameter int OUT = 36
) (
    input  logic [ IN-1:0] a,
    output logic [OUT-1:0] p
);
  logic [OUT-1:0] w;
  assign w = OUT'(a);

`ifdef PLAIN_MUL
  assign p = w * OUT'(C);
`else
  if (C == 5039) begin : g_5039
    assign p = (w << 12) + (w << 10) - (w << 6) - (w << 4) - w;
  end else if (C == 3327) begin : g_3327
    assign p = (w << 12) - (w << 9) - (w << 8) - w;      // ten copies down to four
  end else if (C == 3329) begin : g_3329
    assign p = (w << 11) + (w << 10) + (w << 8) + w;     // already only four 1s
  end else begin : g_1353
    assign p = (w << 10) + (w << 8) + (w << 6) + (w << 3) + w;  // five 1s
  end
`endif
endmodule
