#!/bin/bash
# Runs the exhaustive test of stage 4 on the synthesized gates instead of the RTL: the
# fastest and the smallest netlist of every design. Needs build/syn and results/stage5_chosen.txt.
# LIB is the tt liberty file. It also describes what each cell computes, and Yosys turns
# that back into plain Verilog for the simulator.
set -e
CHOSEN=${CHOSEN:-results/stage5_chosen.txt}
for col in 1 2; do
  B=build/gates/$col
  rm -rf "$B"; mkdir -p "$B"
  i=0
  script="read_liberty -ignore_miss_func $LIB; design -save cells;"
  while read -r fast small; do
    if [ $col = 1 ]; then n=$fast; else n=$small; fi
    script="$script design -load cells; read_verilog build/syn/$n.v; hierarchy -check -top reducer;"
    script="$script flatten; opt_clean -purge; yosys_rename; write_verilog -noattr $B/gate$i.v;"
    script="${script/yosys_rename/rename reducer gate$i}"
    i=$((i+1))
  done < "$CHOSEN"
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
  S=$B/obj/sim
  $S range 0 3691862 & a=$!
  $S range 3691862 7383724 & b=$!
  $S range 7383724 11075585 & c=$!
  wait $a
  wait $b
  wait $c
  $S random 1 1000000
  if [ $col = 1 ]; then echo "fastest netlist of all 15 designs: PASSED"; else echo "smallest netlist of all 15 designs: PASSED"; fi
done
