// Method 2: Barrett. Multiply by 5039 = floor(2^24 / 3329), drop 24 bits, and that is
// the quotient or one less. Input range: x up to 3328 * 3328 = 11,075,584.
module core_barrett #(
    parameter int PIPE = 1
) (
    input  logic        clk,
    input  logic [23:0] x,
    output logic [11:0] r
);
  // Step 1: estimate the quotient. Largest product is 55,809,867,776, 36 bits.
  logic [35:0] product;
  mul_const #(.C(5039), .IN(24), .OUT(36)) u_5039 (.a(x), .p(product));

  // Carry the quotient and x forward. Only the low 13 bits of x are needed, see below.
  logic [11:0] quotient;
  logic [12:0] x_low;
  cut #(.W(25), .ON(PIPE >= 2)) c1 (
      .clk, .d({product[35:24], x[12:0]}), .q({quotient, x_low}));

  // Step 2: x - quotient * 3329. The true answer is below 6658, so it fits in 13 bits,
  // and subtraction never lets high bits affect low ones. 13-bit arithmetic is enough.
  logic [12:0] multiple, rough, rough_s3;
  mul_const #(.C(3329), .IN(12), .OUT(13)) u_3329 (.a(quotient), .p(multiple));
  assign rough = x_low - multiple;

  cut #(.W(13), .ON(PIPE >= 3)) c2 (.clk, .d(rough), .q(rough_s3));

  // Step 3: at most one subtraction.
  correct u_correct (.v(rough_s3), .r);

  logic unused;
  assign unused = &product[23:0];
endmodule
