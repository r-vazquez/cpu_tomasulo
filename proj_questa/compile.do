# Builds the work library and compiles the design and the testbench.
#
#   do compile.do
#
# Run it from this directory, or from the cpu_tomasulo directory above it.

if {[file exists ./paths.do]} { do ./paths.do } else { do ./proj_questa/paths.do }

# a fresh library every time, so a stale compile can never be picked up
if {[file exists $here/work]} {
	vdel -lib $here/work -all
}
vlib $here/work
vmap work $here/work

echo "--- compiling the RTL ---"
vlog -sv -work $here/work \
	$root/src/i_fetch.sv \
	$root/src/dispatch_unit.sv \
	$root/src/front_end_top.sv \
	$root/src/issue_queue.sv \
	$root/src/ld_st_queue.sv \
	$root/src/issue_unit.sv \
	$root/src/exec_units.sv \
	$root/src/back_end_top.sv \
	$root/src/cpu_top.sv

echo "--- compiling the testbench ---"
vlog -sv -work $here/work $root/src/tb/cpu_tb.sv

echo "--- compile finished ---"
