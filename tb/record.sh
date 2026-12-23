#!/bin/sh
# Runs record.sv and writes ui/rtl_trace.js. Run from the project folder.
set -e
B=${BUILD:-build}/record
mkdir -p "$B"
${VERILATOR:-verilator} --binary -j ${JOBS:-3} --top-module record --Mdir "$B" -o record rtl/*.sv tb/record.sv > /dev/null
{
  echo "// Written by tb/record.sh from a Verilator run of the RTL. Do not edit."
  echo "// [design, clock, in_valid, x, valid bits, x_q, a, b, c, d, r]"
  echo "const RTL_TRACE = ["
  "$B/record" | grep '^\['
  echo "];"
} > ui/rtl_trace.js
