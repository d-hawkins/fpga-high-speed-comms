set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/xsim/xsim.tcl"

if {![info exists ENABLE_AN]} { set ENABLE_AN 1 }

set SNAPSHOT   "tb_top_an${ENABLE_AN}_sim"
set VIVADO_DIR "$REPO/boards/xilinx/kcu105/pg047_sgmii_ddr4/vivado"
set AN1_SYS    "$VIVADO_DIR/build/an1/export_sim/system/xsim"
set AN1_PHY    "$VIVADO_DIR/build/an1/export_sim/pg047_sgmii_an_phy/xsim"
set AN0_PHY    "$VIVADO_DIR/build/an0/export_sim/pg047_sgmii_fixed1g_phy/xsim"

if {![file exists "xsim.ini"]} {
	xsim_compile_exports [list $AN1_SYS $AN1_PHY $AN0_PHY] [dict create \
		xil_defaultlib  "$AN1_PHY/xsim.dir/xil_defaultlib" \
		xil_fixed1g_lib "$AN0_PHY/xsim.dir/xil_defaultlib" \
		xil_bd_lib      "$AN1_SYS/xsim.dir/xil_defaultlib" \
	] "$AN1_SYS/xsim.ini"
}

set bd_libs [xsim_extract_bd_libs [list "$AN1_SYS/xelab.bat" "$AN1_SYS/system.sh"]]

set VIV_TB   "$::env(XILINX_VIVADO)/data/ip/xilinx/ddr4_v2_2/data/dlib/ultrascale/ddr4_sdram/tb"
set VIV_DDR4 "$VIV_TB/ddr4_model"
set MOD_DDR4 "$REPO/boards/xilinx/kcu105/models/ddr4"

set XVLOG_ARGS [list \
	-L xilinx_vip -L xil_bd_lib \
	-i "$MOD_DDR4" -i "$VIV_DDR4" \
	-d DDR4_4G_X16 -d FIXED_2400 -d SILENT \
	"$MOD_DDR4/ddr4_sdram_model_wrapper.sv" \
	"$MOD_DDR4/kcu105_ddr4.sv"             \
]

set XELAB_ARGS [list \
	-generic_top "ENABLE_AN=$ENABLE_AN" \
	-L xil_defaultlib -L xil_fixed1g_lib -L xil_bd_lib \
	-L gig_ethernet_pcs_pma_v17_0_0 {*}$bd_libs \
]

source "$REPO/scripts/xsim/sim_default.tcl"
