#!/bin/bash
# Stage 5: synthesizes every design at many clock targets, then times every netlist.
# Runs inside the LibreLane image, see syn/run.sh.
set -e
cd /work
LIBS=/pdk/ciel/sky130/versions/8afc8346a57fe1ab7934ba5a6056ea8b43078e71/sky130A/libs.ref/sky130_fd_sc_hd/lib
export LIB=$LIBS/sky130_fd_sc_hd__tt_025C_1v80.lib

one() {  # FOLDER DEFINE RECIPE METHOD PIPE PERIOD
  export DEFINE=$2 RECIPE=$3 METHOD=$4 PIPE=$5 PERIOD=$6 OUT=$1/m$4_p$5_t$6
  yosys -q -c syn/synth.tcl > "$OUT.log" 2>&1 || { echo "FAILED $OUT"; exit 255; }
}
export -f one

sweep() {  # FOLDER DEFINE RECIPE METHODS
  rm -rf "$1"; mkdir -p "$1"
  for method in $4; do for pipe in 1 2 3; do
    for ps in 1000 2000 2500 3000 3500 4000 5000 6500 8000 11000 15000 20000; do
      echo "$method $pipe $ps"
    done
  done; done | xargs -P 3 -L 1 bash -c 'one "$0" "$1" $2 $3 $4 $5' "$1" "$2" "$3"
  CORNER=tt DIR=$1 sta -no_splash -exit syn/sta.tcl > "$1/sta_tt.txt"
  LIB=$LIBS/sky130_fd_sc_hd__ss_100C_1v60.lib CORNER=ss DIR=$1 sta -no_splash -exit syn/sta.tcl > "$1/sta_ss.txt"
}

for recipe in fast small; do
  sweep build/syn/recoded/$recipe "" $recipe "0 1 2 3 4"
  sweep build/syn/plain_mul/$recipe "-DPLAIN_MUL" $recipe "1 2 4"
done
{ yosys --version; echo "OpenSTA $(sta -version)"; } > build/syn/tools.txt
