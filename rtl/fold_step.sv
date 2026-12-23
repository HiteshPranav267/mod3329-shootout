// One fold: high * 767 + low, where high is bit 12 and up. No multiplier.
module fold_step #(
    parameter int IN  = 24,  // input width
    parameter int OUT = 21   // output width
) (
    input  logic [ IN-1:0] v,
    output logic [OUT-1:0] y
);
  logic [OUT-1:0] high, low;
  assign high = OUT'(v[IN-1:12]);
  assign low  = OUT'(v[11:0]);
  assign y = (high << 9) + (high << 8) - high + low;
endmodule
