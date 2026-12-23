#!/bin/sh
# Can the testbench fail? Break the RTL on purpose, one bug at a time, and check that
# every bug is caught. Run from the project folder.
set -e
B=${BUILD:-build}/mutants
rm -rf "$B"
mkdir -p "$B"

# mutant NAME FILE SED_EDIT
mutant() {
  mkdir -p "$B/$1"
  cp rtl/*.sv "$B/$1/"
  sed -i "$3" "$B/$1/$2"
  if cmp -s "rtl/$2" "$B/$1/$2"; then echo "$1: the edit changed nothing"; exit 1; fi
  LINT=-Wno-fatal sh tb/build.sh "$B/$1" "$B/$1/obj" > "$B/$1/build.log" 2>&1
  if "$B/$1/obj/sim" range 0 11075585 > "$B/$1/log"; then
    echo "NOT CAUGHT  $1"; exit 1
  fi
  echo "caught      $1: $(tail -1 "$B/$1/log" | cut -d, -f1)"
  sed -n 1p "$B/$1/log"
}

mutant reciprocal_one_too_small mul_const.sv       "s/- (w << 4) - w;/- (w << 4) - (w << 1);/"
mutant carry_forgotten          mont_add.sv        "s/ + 12'(low_nonzero)//"
mutant carry_always_added       mont_add.sv        "s/12'(low_nonzero)/12'd1 + (12'd0 \& 12'(low_nonzero))/"
mutant fold_wire_too_narrow     core_fold.sv       "s/logic \[16:0\] v3, v3_q/logic [15:0] v3, v3_q/; s/OUT(17)/OUT(16)/; s/IN(17)/IN(16)/; s/W(17)/W(16)/"
mutant valid_one_clock_early    reducer.sv         "s/assign out_valid = valid\[PIPE\]/assign out_valid = valid[PIPE-1]/"
echo "ALL MUTANTS CAUGHT"
