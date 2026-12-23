#!/bin/bash
# Keeps the raw reports behind the results table in the repo. Run after the table tool.
set -e
rm -rf results/stage5_reports
mkdir -p results/stage5_reports
while read -r fast small; do
  for n in $fast $small; do
    recipe=$(basename "$(dirname "$n")")
    for e in stat tt.rpt ss.rpt; do cp "build/syn/$n.$e" "results/stage5_reports/${recipe}_$(basename "$n").$e"; done
  done
done < results/stage5_chosen.txt
cp build/syn/tools.txt results/stage5_tools.txt
