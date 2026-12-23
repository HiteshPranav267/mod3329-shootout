// Method 4: shift and add. 2^12 leaves remainder 767 = 512 + 256 - 1, so the bits above
// bit 11 can be folded down with shifts and adds. Five folds, then one correction.
// Input range: x up to 3328 * 3328. Stage 2 showed the value is then at most 6396.
module core_fold #(
    parameter int PIPE = 1
) (
    input  logic        clk,
    input  logic [23:0] x,
    output logic [11:0] r
);
  // Widths come from the largest values found in stage 2.
  logic [20:0] v1;
  logic [18:0] v2, v2_q;
  logic [16:0] v3, v3_q;
  logic [14:0] v4, v4_q;
  logic [12:0] v5;

  fold_step #(.IN(24), .OUT(21)) f1 (.v(x),    .y(v1));
  fold_step #(.IN(21), .OUT(19)) f2 (.v(v1),   .y(v2));
  cut #(.W(19), .ON(PIPE == 3)) c2 (.clk, .d(v2), .q(v2_q));
  fold_step #(.IN(19), .OUT(17)) f3 (.v(v2_q), .y(v3));
  cut #(.W(17), .ON(PIPE == 2)) c3 (.clk, .d(v3), .q(v3_q));
  fold_step #(.IN(17), .OUT(15)) f4 (.v(v3_q), .y(v4));
  cut #(.W(15), .ON(PIPE == 3)) c4 (.clk, .d(v4), .q(v4_q));
  fold_step #(.IN(15), .OUT(13)) f5 (.v(v4_q), .y(v5));

  correct u_correct (.v(v5), .r);
endmodule
