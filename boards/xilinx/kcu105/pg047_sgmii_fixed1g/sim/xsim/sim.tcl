set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/xsim/xsim.tcl"

set IP_EXPORT "$REPO/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim"

if {![file exists "xsim.ini"]} {
	xsim_compile_exports [list $IP_EXPORT] [dict create \
		xil_defaultlib "$IP_EXPORT/xsim.dir/xil_defaultlib" \
	]
}

set XELAB_ARGS [list -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0]
source "$REPO/scripts/xsim/sim_default.tcl"
