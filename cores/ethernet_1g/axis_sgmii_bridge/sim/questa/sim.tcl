set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/questa.tcl"
questasim_tool_check

set TESTS [list \
	axis_sgmii_smoke_test \
	axis_sgmii_size_sweep_test \
	axis_sgmii_backpressure_test \
	axis_sgmii_flow_ctrl_test \
	axis_sgmii_err_inject_test \
]

if {![info exists VENDOR]}    { set VENDOR "xilinx" }
if {![info exists ENABLE_AN]} { set ENABLE_AN 1 }
if {![info exists VERBOSITY]} { set VERBOSITY "UVM_MEDIUM" }

set PG047_DIR "$REPO/boards/xilinx/kcu105"
set CSV_AN    "$PG047_DIR/pg047_sgmii_an/ip/build/sim_files.csv"
set CSV_FIX   "$PG047_DIR/pg047_sgmii_fixed1g/ip/build/sim_files.csv"

questa_init_work

if {[string equal $VENDOR "xilinx"]} {
	if {![file exists $CSV_AN] || ![file exists $CSV_FIX]} {
		error "Error: Missing IP sim_files.csv! Run 'make -C $PG047_DIR/pg047_sgmii_an/ip' and 'pg047_sgmii_fixed1g/ip' first."
	}

	if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
		set libs_fix [questa_compile_csv $CSV_FIX {xil_defaultlib xil_fixed1g_lib}]
		set libs_an  [questa_compile_csv $CSV_AN]
		set ::BRIDGE_CSV_LIBS [list {*}$libs_fix {*}$libs_an]

		set lib_args [questa_lib_args $::BRIDGE_CSV_LIBS]
		questa_vlog {*}$lib_args -f ../compile.f

		if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
			return
		}
	} else {
		set t0 [read_sim_files_csv $CSV_FIX]
		set t1 [read_sim_files_csv $CSV_AN]
		set ::BRIDGE_CSV_LIBS [list xil_fixed1g_lib {*}[get_sim_libraries $t1]]
	}

	set lib_args [questa_lib_args $::BRIDGE_CSV_LIBS]
	set vsim_args [list \
		-gENABLE_AN=$ENABLE_AN \
		+nowarnTFMPC -suppress 8683 \
		{*}$lib_args \
	]
	set glbl_top "work.glbl"
} elseif {[string equal $VENDOR "microchip"]} {
	if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
		questa_vlog -f ../compile.f
		if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
			return
		}
	}
	set vsim_args [list -gENABLE_AN=$ENABLE_AN]
	set glbl_top "none"
} else {
	error "Unsupported VENDOR='$VENDOR'. Expected 'xilinx' or 'microchip'."
}

questa_define_uvm_tests $TESTS work.tb_top $vsim_args $glbl_top

if {[info exists TEST_NAME]} {
	$TEST_NAME $VERBOSITY
}

