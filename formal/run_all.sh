#!/bin/sh
# Stage 6: runs every formal task on the Barrett RTL, then shows that the proof fails when
# the design is broken. Run from the project folder.
set -e
B=${BUILD:-build}/formal
rm -rf "$B"
mkdir -p "$B"
sby -f -d "$B/pipe1" formal/barrett.sby pipe1 > "$B/pipe1.log" & a=$!
sby -f -d "$B/pipe2" formal/barrett.sby pipe2 > "$B/pipe2.log" & b=$!
wait $a
wait $b
sby -f -d "$B/pipe3" formal/barrett.sby pipe3 > "$B/pipe3.log" & a=$!
sby -f -d "$B/cover1" formal/barrett.sby cover1 > "$B/cover1.log" & b=$!
wait $a
wait $b
sby -f -d "$B/cover3" formal/barrett.sby cover3 > "$B/cover3.log"

# The same proof on a copy with the reciprocal one too small. It must find a wrong answer.
mkdir -p "$B/broken"
cp -r rtl formal "$B/broken/"
sed -i "s/- (w << 4) - w;/- (w << 4) - (w << 1);/" "$B/broken/rtl/mul_const.sv"
if cmp -s rtl/mul_const.sv "$B/broken/rtl/mul_const.sv"; then echo "broken copy is not broken"; exit 1; fi
if (cd "$B/broken" && sby -f -d out formal/barrett.sby pipe1) > "$B/broken.log"; then
  echo "the proof did not notice the broken design"; exit 1
fi
grep -q "DONE (FAIL" "$B/broken.log"

for t in pipe1 pipe2 pipe3 cover1 cover3 broken; do
  echo "$t: $(grep -o 'Elapsed clock time.*' "$B/$t.log" | sed 's/.*secs)\]: //') $(grep -o 'successful proof by.*' "$B/$t.log") $(grep -o 'DONE.*' "$B/$t.log")"
done
grep -o 'Assert failed.*' "$B/broken.log" | head -1
echo "ALL AS EXPECTED"
