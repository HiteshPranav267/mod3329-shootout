#!/bin/sh
# Stage 4: every x from 0 to 11,075,584 through all 15 designs, split over 4 processes,
# plus 4 random runs with gaps and resets. Run from the project folder.
set -e
B=${BUILD:-build/tb}
sh tb/build.sh rtl "$B" > /dev/null
S=$B/sim
$S range 0 2768897 & a=$!
$S range 2768897 5537793 & b=$!
$S range 5537793 8306689 & c=$!
$S range 8306689 11075585 & d=$!
# One wait per line: with "set -e" a failure in "wait a && wait b" would be ignored.
wait $a
wait $b
wait $c
wait $d
$S random 1 1000000 & a=$!
$S random 2 1000000 & b=$!
$S random 3 1000000 & c=$!
$S random 4 1000000 & d=$!
wait $a
wait $b
wait $c
wait $d
echo "ALL PASSED"
