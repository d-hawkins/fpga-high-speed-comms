set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/xsim/xsim.tcl"

if {![info exists VENDOR]}    { set VENDOR "xilinx" }
if {![info exists ENABLE_AN]} { set ENABLE_AN 1 }

set SNAPSHOT "tb_top_${VENDOR}_an${ENABLE_AN}_sim"

if {[string equal $VENDOR "xilinx"]} {
	set PG047_DIR "$REPO/boards/xilinx/kcu105"
	set AN_EXP    "$PG047_DIR/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/xsim"
	set FIX_EXP   "$PG047_DIR/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim"

	if {![file exists "xsim.ini"]} {
		xsim_compile_exports [list $AN_EXP $FIX_EXP] [dict create \
			xil_defaultlib  "$AN_EXP/xsim.dir/xil_defaultlib" \
			xil_fixed1g_lib "$FIX_EXP/xsim.dir/xil_defaultlib" \
		]
	}

	set XELAB_ARGS [list \
		-generic_top ENABLE_AN=$ENABLE_AN \
		-L xil_defaultlib -L xil_fixed1g_lib -L gig_ethernet_pcs_pma_v17_0_0 \
	]
} elseif {[string equal $VENDOR "microchip"]} {
	set XELAB_ARGS [list -generic_top ENABLE_AN=$ENABLE_AN]
} else {
	error "Unsupported VENDOR='$VENDOR'. Expected 'xilinx' or 'microchip'."
}

source "$REPO/scripts/xsim/sim_default.tcl"
