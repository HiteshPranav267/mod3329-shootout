// First half of a Montgomery pass: m = low * 3327 mod 2^16, the number of times to add 3329.
module mont_m (
    input  logic [15:0] low,
    output logic [15:0] m
);
  assign m = low * 16'd3327;  // 16-bit result, so the "mod 2^16" is free
endmodule

