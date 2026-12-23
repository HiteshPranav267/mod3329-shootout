#!/bin/bash
# Runs the exhaustive test of stage 4 on gates instead of RTL. From the project folder:
#   LIB=path/to/tt.lib bash syn/check_netlists.sh synthesis   # fastest and smallest netlists
#   LIB=path/to/tt.lib bash syn/check_netlists.sh layout      # netlists after place and route
# LIB is the liberty file. It also describes what each cell computes, and Yosys turns that
# back into plain Verilog for the simulator.
set -e

check() {  # NAME NETLIST x 15, in the order of tb/all_reducers.sv
  local name=$1; shift
  local B=build/gates/$name i=0 k f
  rm -rf "$B"; mkdir -p "$B"
  local script="read_liberty -ignore_miss_func $LIB; design -save cells;"
  for f in "$@"; do
    # Tap and fill cells have no signal pins and no function, so the library does not list them.
    script="$script design -load cells; read_verilog $f; delete t:sky130_fd_sc_hd__tapvpwrvgnd_1 t:sky130_fd_sc_hd__fill_*; hierarchy -check -top reducer;"
    script="$script flatten; opt_clean -purge; rename reducer gate$i; write_verilog -noattr $B/gate$i.v;"
    i=$((i+1))
  done
  [ $i = 15 ] || { echo "expected 15 netlists, got $i"; exit 1; }
  yosys -q -p "$script"
  {
    echo "module all_reducers (input logic clk, rst, in_valid, input logic [23:0] x,"
    echo "  output logic [14:0] out_valid, output logic [11:0] r[15]);"
    for ((k = 0; k < i; k++)); do
      echo "  gate$k u$k (.clk, .rst, .in_valid, .x, .out_valid(out_valid[$k]), .r(r[$k]));"
    done
    echo "endmodule"
  } > "$B/all_reducers.sv"
  verilator -Wno-fatal -Wno-lint --cc --exe --build -j 3 -O3 -CFLAGS -O2 --top-module all_reducers \
    --Mdir "$B/obj" -o sim "$B"/gate*.v "$B/all_reducers.sv" tb/tb_main.cpp > "$B/build.log" 2>&1
  local S=$B/obj/sim a b c
  $S range 0 3691862 & a=$!
  $S range 3691862 7383724 & b=$!
  $S range 7383724 11075585 & c=$!
  wait $a
  wait $b
  wait $c
  $S random 1 1000000
  echo "$name netlist of all 15 designs: PASSED"
}

if [ "$1" = layout ]; then
  check post-layout build/layout/m{0,1,2,3,4}_p{1,2,3}.nl.v
else
  check fastest $(cut -d' ' -f1 results/stage5_chosen.txt | sed 's|.*|build/syn/&.v|')
  check smallest $(cut -d' ' -f2 results/stage5_chosen.txt | sed 's|.*|build/syn/&.v|')
fi
