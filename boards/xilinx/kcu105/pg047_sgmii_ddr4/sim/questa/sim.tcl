# -----------------------------------------------------------------------------
# boards/xilinx/kcu105/pg047_sgmii_ddr4/sim/questa/sim.tcl
# Standalone QuestaSim simulation script for KCU105 PG047 SGMII DDR4 Demo.
#
# Interactive GUI usage:
#   cd boards/xilinx/kcu105/pg047_sgmii_ddr4/sim/questa
#   source sim.tcl
#   kcu105_ddr4_smoke_test
#   kcu105_ddr4_burst_test
# -----------------------------------------------------------------------------

set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/questa.tcl"
questasim_tool_check

set TESTS [questa_read_tests "../tests.lst"]

if {![info exists ENABLE_AN]} { set ENABLE_AN 1 }
if {![info exists VERBOSITY]} { set VERBOSITY "UVM_MEDIUM" }

set VIVADO_DIR [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_ddr4/vivado"]
set CSV_AN0    "$VIVADO_DIR/build/an0/sim_files.csv"
set CSV_AN1    "$VIVADO_DIR/build/an1/sim_files.csv"

if {![file exists $CSV_AN0] || ![file exists $CSV_AN1]} {
	error "Error: Missing Vivado sim_files.csv! Run 'make -C $VIVADO_DIR export_sim' first."
}

questa_init_work

if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
	set libs_an0 [questa_compile_csv $CSV_AN0 {xil_defaultlib xil_fixed1g_lib}]
	set libs_an1 [questa_compile_csv $CSV_AN1]

	set ::DEMO_CSV_LIBS [list {*}$libs_an0 {*}$libs_an1]

    questa_compile_kcu105_ddr4 $REPO

	set lib_args [questa_lib_args $::DEMO_CSV_LIBS]
	questa_vlog {*}$lib_args -f ../compile.f

	if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
		return
	}
} else {
	set t0 [read_sim_files_csv $CSV_AN0]
	set t1 [read_sim_files_csv $CSV_AN1]
	set ::DEMO_CSV_LIBS [list xil_fixed1g_lib {*}[get_sim_libraries $t1]]
}

set lib_args [questa_lib_args $::DEMO_CSV_LIBS]
set vsim_args [list \
	-g/tb_top/ENABLE_AN=$ENABLE_AN \
	+nowarnTFMPC -suppress 3015 -suppress 8683 \
	-suppress 10016 -suppress 10017 -suppress 13361 \
	{*}$lib_args \
]

questa_define_uvm_tests $TESTS work.tb_top $vsim_args "work.glbl"

if {[info exists TEST_NAME]} {
	$TEST_NAME $VERBOSITY
}
