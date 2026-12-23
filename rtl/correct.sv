// The final correction: subtract 3329 once if the value is 3329 or more.
// Only right for v below 2 * 3329 = 6658.
module correct (
    input  logic [12:0] v,
    output logic [11:0] r
);
  logic [13:0] diff;
  assign diff = {1'b0, v} - 14'd3329;
  // The top bit is the borrow. 1 means v was smaller than 3329, so keep v.
  assign r = diff[13] ? v[11:0] : diff[11:0];

  logic unused;
  assign unused = diff[12];
endmodule
