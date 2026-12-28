# -----------------------------------------------------------------------------
# boards/xilinx/kcu105/pg047_sgmii_demo/sim/questa/sim.tcl
# Standalone QuestaSim simulation script for KCU105 PG047 SGMII Demo.
#
# Interactive GUI usage:
#   cd boards/xilinx/kcu105/pg047_sgmii_demo/sim/questa
#   source sim.tcl
#   kcu105_smoke_test
#   kcu105_rand_frame_test
# -----------------------------------------------------------------------------

set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/questa.tcl"
questasim_tool_check

set TESTS [list \
	kcu105_smoke_test \
	kcu105_rand_frame_test \
]

if {![info exists ENABLE_AN]} { set ENABLE_AN 1 }
if {![info exists VERBOSITY]} { set VERBOSITY "UVM_MEDIUM" }

set VIVADO_DIR [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_demo/vivado"]
set CSV_AN0    "$VIVADO_DIR/build/an0/sim_files.csv"
set CSV_AN1    "$VIVADO_DIR/build/an1/sim_files.csv"

if {![file exists $CSV_AN0] || ![file exists $CSV_AN1]} {
	error "Error: Missing Vivado sim_files.csv! Run 'make -C $VIVADO_DIR export_sim' first."
}

questa_init_work

# Compile IP & BD libraries from Vivado CSVs + TB when building or interactive
if {([info exists COMPILE_ONLY] && $COMPILE_ONLY) || ![file exists .build_questa.done]} {
	# 1. Compile Fixed-1G IP (an0) mapping its xil_defaultlib -> xil_fixed1g_lib
	set libs_an0 [questa_compile_csv $CSV_AN0 {xil_defaultlib xil_fixed1g_lib}]

	# 2. Compile AN IP + system.bd (an1) into default Vivado libraries
	set libs_an1 [questa_compile_csv $CSV_AN1]

	set ::DEMO_CSV_LIBS [list {*}$libs_an0 {*}$libs_an1]

	# 3. Compile VIPs, RTL, and UVM testbench into work
	set lib_args [questa_lib_args $::DEMO_CSV_LIBS]
	questa_vlog {*}$lib_args -f ../compile.f

	if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
		return
	}
} else {
	# Reload library list when reusing precompiled work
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
