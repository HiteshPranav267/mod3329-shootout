// Second half of a Montgomery pass: (value + m * 3329) / 2^16, where value = {high, low}.
module mont_add (
    input  logic [ 7:0] high,
    input  logic        low_nonzero,
    input  logic [15:0] m,
    output logic [11:0] y
);
  logic [27:0] multiple;
  mul_const #(.C(3329), .IN(16), .OUT(28)) u_3329 (.a(m), .p(multiple));
  // The low 16 bits of the sum are always zero, so there is no need to add them.
  // They still send a carry up, except when both halves were already zero.
  assign y = 12'(high) + multiple[27:16] + 12'(low_nonzero);

  logic unused;
  assign unused = &multiple[15:0];
endmodule
