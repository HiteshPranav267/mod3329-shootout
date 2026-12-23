// Records what every pipeline register holds, clock by clock, for the page to replay.
// One line per design per clock:
//   [design, clock, in_valid, x, valid bits, x_q, a, b, c, d, r]
// where a to d are the registers at the cuts inside the core (0 if there are none).
module record;
  logic clk = 0, rst = 1, in_valid = 0;
  logic [23:0] x = 0;
  int clock = 0;

  localparam int N = 12;
  localparam logic [24:0] IN[N] = '{  // {valid, x}
      {1'b1, 24'd5000000}, {1'b1, 24'd11075583}, {1'b1, 24'd1000000}, {1'b0, 24'd0},
      {1'b1, 24'd11075584}, {1'b1, 24'd3328}, {1'b1, 24'd3329}, 25'd0, 25'd0, 25'd0, 25'd0, 25'd0};

  // On line i, d[] are the four values from the cuts.
  `define SHOW(I, D0, D1, D2, D3) \
    always @(posedge clk) #1 if (!rst) $display("[%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d],", \
        I, clock, in_valid, x, 4'(dut.valid), dut.x_q, D0, D1, D2, D3, dut.r);

  for (genvar i = 0; i < 15; i++) begin : g
    logic out_valid;
    logic [11:0] r;
    reducer #(.METHOD(i / 3), .PIPE(i % 3 + 1)) dut (.clk, .rst, .in_valid, .x, .out_valid, .r);

    if (i % 3 == 0) begin : s
      `SHOW(i, 0, 0, 0, 0)
    end else if (i / 3 == 0) begin : s
      `SHOW(i, dut.g_plain.core.rem_s2, dut.g_plain.core.r, 0, 0)
    end else if (i / 3 == 1) begin : s
      `SHOW(i, dut.g_barrett.core.quotient, dut.g_barrett.core.x_low, dut.g_barrett.core.rough_s3, 0)
    end else if (i / 3 == 2) begin : s
      `SHOW(i, dut.g_montgomery.core.y1_q, dut.g_montgomery.core.m2_q, dut.g_montgomery.core.high_q, dut.g_montgomery.core.nonzero_q)
    end else if (i / 3 == 3) begin : s
      `SHOW(i, dut.g_fold.core.v2_q, dut.g_fold.core.v3_q, dut.g_fold.core.v4_q, 0)
    end else begin : s
      `SHOW(i, dut.g_mont_onepass.core.m_q, dut.g_mont_onepass.core.high_q, dut.g_mont_onepass.core.nonzero_q, dut.g_mont_onepass.core.y_q)
    end
  end

  always #5 clk = ~clk;

  initial begin
    repeat (4) @(negedge clk);
    // Inputs change on the falling edge, so they are steady when the clock rises.
    for (int i = 0; i < N; i++) begin
      {in_valid, x} = IN[i];
      rst = 0;
      clock = i + 1;  // printed just after the next rising edge
      @(negedge clk);
    end
    $finish;
  end
endmodule
