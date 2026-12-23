#!/bin/sh
# Builds the testbench. Usage: tb/build.sh RTL_FOLDER BUILD_FOLDER (from the project folder)
# LINT can hold extra Verilator flags (the mutants need -Wno-fatal).
set -e
mkdir -p "$2"
${VERILATOR:-verilator} $LINT --cc --exe --build -j ${JOBS:-3} -O3 -Wall -CFLAGS -O2 \
  --top-module all_reducers --Mdir "$2" -o sim "$1"/*.sv tb/all_reducers.sv tb/tb_main.cpp
