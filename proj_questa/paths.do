# Works out where the project is and leaves it in CPU_ROOT, so the other
# scripts never depend on which directory the simulator was started in.
#
# Run the scripts from the proj_questa directory, or from the project root,
# or set CPU_ROOT yourself before calling them:
#
#   set CPU_ROOT C:/path/to/cpu_tomasulo
#   do $CPU_ROOT/proj_questa/run.do

if {![info exists ::CPU_ROOT]} {
	if {[file exists ./compile.do] && [file exists ../src/cpu_top.sv]} {
		set ::CPU_ROOT [file normalize ..]
	} elseif {[file exists ./proj_questa/compile.do] && [file exists ./src/cpu_top.sv]} {
		set ::CPU_ROOT [file normalize .]
	} else {
		error "cannot find the project. Change to the cpu_tomasulo/proj_questa directory\
			   first, or set CPU_ROOT to the cpu_tomasulo directory."
	}
}

quietly set root $::CPU_ROOT
quietly set here $::CPU_ROOT/proj_questa
echo "project root: $root"
