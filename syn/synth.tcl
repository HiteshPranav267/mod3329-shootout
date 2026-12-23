# Synthesizes one design at one clock target. Identical recipe for every design.
# Called by syn/sweep.sh, which sets these variables:
#   LIB     SKY130 HD liberty file     METHOD, PIPE   which design
#   DEFINE  extra Verilog define such as -DPLAIN_MUL, or empty
#   PERIOD  clock target in ps         OUT            output name without extension
yosys -import
set lib $::env(LIB)
set out $::env(OUT)

foreach f [lsort [glob rtl/*.sv]] { read_verilog -sv {*}$::env(DEFINE) $f }
hierarchy -check -top reducer -chparam METHOD $::env(METHOD) -chparam PIPE $::env(PIPE)
synth -top reducer -flatten

# Cells meant for special power schemes and probing, not for ordinary logic.
set skip {-dont_use sky130_fd_sc_hd__lpflow* -dont_use sky130_fd_sc_hd__probe*}
dfflibmap {*}$skip -liberty $lib
# -D is the delay target, and -constr turns on buffering and gate sizing.
abc {*}$skip -liberty $lib -constr syn/abc.constr -D $::env(PERIOD)
opt_clean -purge
rename -top reducer
check -mapped -assert
tee -o $out.stat stat -liberty $lib
write_verilog -noattr -noexpr -nohex -nodec $out.v
