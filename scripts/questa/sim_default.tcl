set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/questa.tcl"
questasim_tool_check

if {![info exists TESTS]}           { set TESTS [questa_read_tests "../tests.lst"] }
if {![info exists VERBOSITY]}       { set VERBOSITY "UVM_MEDIUM" }
if {![info exists VLOG_ARGS]}       { set VLOG_ARGS {} }
if {![info exists VSIM_EXTRA_ARGS]} { set VSIM_EXTRA_ARGS {} }
if {![info exists GLBL_TOP]}        { set GLBL_TOP "work.glbl" }

questa_init_work

if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
	vivado_env
	set glbl_files {}
	if {[string equal $GLBL_TOP "work.glbl"]} {
		lappend glbl_files "$::XILINX_VIVADO/data/verilog/src/glbl.v"
	}
	questa_vlog {*}$VLOG_ARGS {*}$glbl_files -f ../compile.f

	if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
		return
	}
}

questa_define_uvm_tests $TESTS work.tb_top $VSIM_EXTRA_ARGS $GLBL_TOP

if {[info exists TEST_NAME]} {
	$TEST_NAME $VERBOSITY
}
