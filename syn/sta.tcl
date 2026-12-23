# OpenSTA: worst setup slack of every netlist from the sweep, in one corner.
# Environment: LIB (liberty for the corner), DIR (folder with the netlists)
read_liberty $::env(LIB)
foreach v [lsort [glob $::env(DIR)/*.v]] {
  set name [file rootname [file tail $v]]
  # Names look like m1_p3_t2000: METHOD 1, PIPE 3, target 2000 ps.
  scan $name "m%d_p%d_t%d" method pipe ps
  set period [expr {$ps / 1000.0}]
  read_verilog $v
  link_design reducer
  create_clock -name clk -period $period [get_ports clk]
  set_input_delay  0 -clock clk [all_inputs -no_clocks]
  set_output_delay 0 -clock clk [all_outputs]
  set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 [all_inputs -no_clocks]
  set_load 0.033442 [all_outputs]
  puts "RESULT $method $pipe $ps [worst_slack -max]"
}
exit
