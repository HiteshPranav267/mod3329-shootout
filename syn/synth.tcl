# Synthesizes one design at one clock target. The recipe is identical for every design.
# syn/sweep.sh sets these environment variables:
#   LIB     SKY130 HD liberty file     METHOD, PIPE   which design
#   PERIOD  clock target in ps         OUT            output name without extension
#   RECIPE  fast or small, see below
#   DEFINE  extra Verilog define such as -DPLAIN_MUL, or empty
yosys -import
set lib $::env(LIB)
set out $::env(OUT)

read_liberty -lib $lib   ;# cell names and pin directions, needed by "check" below
foreach f [lsort [glob rtl/*.sv]] { read_verilog -sv {*}$::env(DEFINE) $f }
hierarchy -check -top reducer -chparam METHOD $::env(METHOD) -chparam PIPE $::env(PIPE)
synth -top reducer -flatten

# Cells meant for special power schemes and probing, not for ordinary logic.
set skip {-dont_use sky130_fd_sc_hd__lpflow* -dont_use sky130_fd_sc_hd__probe*}
dfflibmap {*}$skip -liberty $lib
# syn/fast.abc and syn/small.abc: simplify the logic, pick cells (for speed or for area),
# add buffers, then size the gates for the clock target {D}.
# The recipe has to be passed inline, after a +. Yosys does not fill in {D} when -script
# names a file, and then the clock target silently does nothing.
set f [open syn/$::env(RECIPE).abc]; set recipe [string trim [read $f]]; close $f
abc {*}$skip -liberty $lib -constr syn/abc.constr -D $::env(PERIOD) -script "+$recipe"
opt_clean -purge
yosys rename -top reducer   ;# plain "rename" is a Tcl command
check -mapped -assert
tee -o $out.stat stat -liberty $lib
write_verilog -noattr -noexpr -nohex -nodec $out.v
