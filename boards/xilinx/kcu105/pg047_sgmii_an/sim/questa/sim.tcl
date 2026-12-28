set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/questa.tcl"
questasim_tool_check

set TESTS [list \
	pg047_1000m_test \
	pg047_100m_test \
	pg047_10m_test \
	pg047_err_inject_test \
	pg047_frame_stress_test \
	pg047_reconfig_speed_test \
]

if {![info exists VERBOSITY]} { set VERBOSITY "UVM_MEDIUM" }

set IP_DIR [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_an/ip"]
set CSV_IP "$IP_DIR/build/sim_files.csv"

if {![file exists $CSV_IP]} {
	error "Error: Missing IP sim_files.csv! Run 'make -C $IP_DIR' first."
}

questa_init_work

if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
	set ::AN_CSV_LIBS [questa_compile_csv $CSV_IP]
	set lib_args [questa_lib_args $::AN_CSV_LIBS]
	questa_vlog {*}$lib_args -f ../compile.f

	if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
		return
	}
} else {
	set t0 [read_sim_files_csv $CSV_IP]
	set ::AN_CSV_LIBS [get_sim_libraries $t0]
}

set lib_args [questa_lib_args $::AN_CSV_LIBS]
set vsim_args [list \
	+nowarnTFMPC -suppress 8683 \
	{*}$lib_args \
]

questa_define_uvm_tests $TESTS work.tb_top $vsim_args "work.glbl"

if {[info exists TEST_NAME]} {
	$TEST_NAME $VERBOSITY
}

