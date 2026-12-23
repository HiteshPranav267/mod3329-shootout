# OpenSTA: worst setup slack of every netlist from the sweep, in one corner.
# Environment: LIB (liberty for the corner), CORNER (its name), DIR (folder of netlists)
# No layout exists yet, so wires have no resistance or capacitance and the clock is ideal.
read_liberty $::env(LIB)
foreach v [lsort [glob $::env(DIR)/*.v]] {
  set name [file rootname [file tail $v]]
  # Names look like m1_p3_t2000: METHOD 1, PIPE 3, target 2000 ps.
  scan $name "m%d_p%d_t%d" method pipe ps
  read_verilog $v
  link_design reducer
  create_clock -name clk -period [expr {$ps / 1000.0}] [get_ports clk]
  set_input_delay  0 -clock clk [all_inputs -no_clocks]
  set_output_delay 0 -clock clk [all_outputs]
  set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 [all_inputs -no_clocks]
  set_load 0.033442 [all_outputs]
  puts "RESULT $method $pipe $ps [format %.4f [worst_slack -max]]"
  report_checks -path_delay max -fields {fanout cap slew} > $::env(DIR)/$name.$::env(CORNER).rpt
}
exit
