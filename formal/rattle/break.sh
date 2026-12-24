#!/bin/bash
# Can the proof fail? Plants one mistake at a time and expects Rattle to refuse each one.
# Usage, in Linux or WSL:  RATTLE=/path/to/repository/rattle bash break.sh
cd "$(dirname "$0")"
rattle=${RATTLE:?set RATTLE to the rattle folder inside the Rattle repository}
keep=$(mktemp -d)
cp src/main.rt "$keep/"
restore() { cp "$keep/main.rt" src/main.rt; }
trap 'restore; rm -rf "$keep"' EXIT
bad=0

check() { # name, change to the code
  restore
  sed -i "$2" src/main.rt
  if cmp -s "$keep/main.rt" src/main.rt; then
    echo "NOT PLANTED: $1"; bad=1; return
  fi
  log=$(bazel run --override_module=rattle="$rattle" //:barrett.dev 2>&1); code=$?
  log=$(echo "$log" | sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g')
  why=$(echo "$log" | grep -E '^error' | head -1
        echo "$log" | grep -oE '^ +--> [a-zA-Z/.]+:[0-9]+' | head -1
        echo "$log" | grep -oE '^ +goal [a-z0-9-]+, line [0-9]+' | tr -s ' ' | paste -sd ';')
  if [ $code -ne 0 ] && [ -n "$why" ]; then echo "refused: $1"; echo "$why" | sed '/^$/d; s/^ */    /'
  else echo "ACCEPTED, this is a problem: $1"; bad=1; fi
}

check "reciprocal one too small"            's/^const M: u64 = 5039;/const M: u64 = 5038;/'
check "reciprocal one too big"              's/^const M: u64 = 5039;/const M: u64 = 5040;/'
check "shift by 23 instead of 24"           's/product >> 24/product >> 23/'
check "correction misses a rest of exactly 3329" 's/if rest >= Q/if rest > Q/'
check "no correction at all"                's/if rest >= Q { rest - Q } else { rest }/rest/'
check "product kept in 32 bits"             's/let product = x as u64 \* M;/let product = (x * M as u32) as u64;/'
check "false claim: works for every 32-bit x" 's/requires { x < 2 ^ 24 }/requires { x < 2 ^ 32 }/'
[ $bad = 0 ] && echo "every mistake was refused"
exit $bad
