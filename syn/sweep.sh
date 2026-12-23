#!/bin/sh
# Stage 5, first half: synthesizes every design at a range of clock targets.
# Usage: LIB=path/to/sky130_fd_sc_hd__tt_025C_1v80.lib sh syn/sweep.sh OUT_FOLDER
# Environment: DEFINE (optional, e.g. -DPLAIN_MUL), JOBS (default 3)
set -e
export LIB DEFINE="${DEFINE:-}"
OUT_DIR=$1
mkdir -p "$OUT_DIR"
for method in 0 1 2 3 4; do
  for pipe in 1 2 3; do
    for ps in 500 1000 1500 2000 2500 3000 4000 5000 6000 8000 12000 20000; do
      echo "$method $pipe $ps"
    done
  done
done | xargs -P "${JOBS:-3}" -L 1 sh -c '
  export METHOD=$1 PIPE=$2 PERIOD=$3 OUT=$0/m$1_p$2_t$3
  yosys -q -c syn/synth.tcl > "$OUT.log" 2>&1 || { echo "FAILED m$1 p$2 t$3"; exit 255; }
' "$OUT_DIR"
echo "netlists: $(ls "$OUT_DIR"/*.v | wc -l)"
