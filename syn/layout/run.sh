#!/bin/bash
# Takes designs all the way to layout with LibreLane (placement, clock tree, routing, DRC, LVS,
# timing with real wires) and saves the final metrics, violations included.
# From Git Bash, in the project folder, after the sweep:
#   bash syn/layout/run.sh "2" "0 1 2 3 4"      # pipeline stages, then methods
#
# LibreLane's own synthesis is skipped. It gets the fastest netlist of each design from the
# sweep, the same gates that passed the exhaustive test (results/stage5_chosen.txt).
#
# Same settings for all. The clock target follows one rule: 1.1 times the shortest period
# that design reached after synthesis (tt). That is tight on purpose: with an easy target the
# tool stops improving as soon as it is met. A missed target is recorded, not hidden.
export MSYS_NO_PATHCONV=1
HERE=$(pwd -W 2>/dev/null || pwd)
mkdir -p build/layout results/stage5_layout
for pipe in $1; do for method in $2; do
  key=m${method}_p$pipe
  [ -s "results/stage5_layout/$key.json" ] && continue
  period=$(awk -F, -v m="$method" -v p="$pipe" '$1=="recoded" && $3==m && $4==p && (!b || $7<b) {b=$7}
    END {printf "%.1f", 1.1*b}' results/stage5_sweep.csv)
  W=build/layout/$key
  rm -rf "$W"; mkdir -p "$W/src"; cp rtl/*.sv "$W/src/"
  netlist=$(grep "/${key}_t" results/stage5_chosen.txt | cut -d" " -f1)
  # The assign lines only give wires a second name, and LibreLane refuses them. Dropping them
  # is checked afterwards by running the final netlist through the exhaustive test.
  grep -v '^ *assign ' "build/syn/$netlist.v" > "$W/netlist.v"
  echo '{"nl": "/work/netlist.v", "metrics": {}}' > "$W/start.json"
  sed "s/\"CLOCK_PERIOD\": [0-9.]*/\"CLOCK_PERIOD\": $period/; s/METHOD=1/METHOD=$method/; s/PIPE=3/PIPE=$pipe/" \
    syn/layout/config.json > "$W/config.json"
  start=$(date +%s)
  docker run --rm --name mod3329-layout --memory 2g --cpus 3 -v ece-pdk:/pdk -v "$HERE/$W:/work" -w /work \
    ghcr.io/librelane/librelane:3.0.19 librelane --pdk-root /pdk --pdk sky130A -j 3 --run-tag r \
    --with-initial-state /work/start.json --skip Yosys.Synthesis /work/config.json > "$W/log.txt" 2>&1
  status=$?
  took=$(($(date +%s) - start))
  if ! [ -s "$W/runs/r/final/metrics.json" ]; then
    echo "$key NOT FINISHED: target $period ns, $took s, exit $status, see $W/log.txt"
    if [ $status = 137 ] || grep -qiE 'SIGKILL|killed|signal 9|exit code -9|out of memory' "$W/log.txt"; then echo "looks like it ran out of memory"; fi
    exit 1
  fi
  cp "$W/runs/r/final/metrics.json" "results/stage5_layout/$key.json"
  cp "$W/runs/r/final/nl/reducer.nl.v" "build/layout/$key.nl.v"
  echo "$key finished: target $period ns, $took s, exit $status"
done; done
