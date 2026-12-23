// First half of a Montgomery pass: m = low * 3327 mod 2^16, the number of times to add 3329.
module mont_m (
    input  logic [15:0] low,
    output logic [15:0] m
);
  // Keeping only 16 bits is the "mod 2^16", for free.
  mul_const #(.C(3327), .IN(16), .OUT(16)) u_3327 (.a(low), .p(m));
endmodule

