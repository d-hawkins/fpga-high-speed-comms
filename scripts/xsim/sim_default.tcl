# -----------------------------------------------------------------------------
# scripts/xsim/sim_default.tcl
# Generic standalone Vivado XSIM compile/elaborate & UVM runner.
# -----------------------------------------------------------------------------

set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/xsim/xsim.tcl"

if {![info exists TESTS]}      { set TESTS [xsim_read_tests "../tests.lst"] }
if {![info exists SNAPSHOT]}   { set SNAPSHOT "tb_top_sim" }
if {![info exists XVLOG_ARGS]} { set XVLOG_ARGS {} }
if {![info exists XELAB_ARGS]} { set XELAB_ARGS {} }
if {![info exists XSIM_ARGS]}  { set XSIM_ARGS {} }
if {![info exists VERBOSITY]}  { set VERBOSITY "UVM_MEDIUM" }
if {![info exists DEBUG_LVL]}  { set DEBUG_LVL "typical" }
if {![info exists GUI_MODE]}   { set GUI_MODE 0 }
if {![info exists LOG_FILE]}   { set LOG_FILE "" }

if {[info commands run] ne "" && [info commands get_waves] ne ""} {
	set in_gui 0
	if {[file exists xsim_args.f]} {
		set fd [open xsim_args.f r]
		if {[string match "*GUI_MODE=1*" [read $fd]]} {
			set in_gui 1
		}
		close $fd
	}
	if {$in_gui} {
		if {[file exists wave.tcl]} {
			source wave.tcl
		}
		log_wave -recursive *
	}
	run all
	return
}

if {([info exists BUILD_ONLY] && $BUILD_ONLY) || ![file exists "xsim.dir/$SNAPSHOT"]} {
	xsim_build $SNAPSHOT $XVLOG_ARGS $XELAB_ARGS $DEBUG_LVL
	if {[info exists BUILD_ONLY] && $BUILD_ONLY} {
		return
	}
}

xsim_define_uvm_tests $TESTS $SNAPSHOT $XSIM_ARGS

if {[info exists TEST_NAME]} {
	xsim_run_uvm_test $TEST_NAME $SNAPSHOT $XSIM_ARGS $VERBOSITY $GUI_MODE $LOG_FILE
}
