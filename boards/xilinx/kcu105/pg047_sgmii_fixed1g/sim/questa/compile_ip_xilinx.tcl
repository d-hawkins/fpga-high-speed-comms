# ----------------------------------------------------------------------------
# compile_ip_xilinx.tcl
# Compiles and maps Xilinx KCU105 PG047 SGMII Fixed-1G IP library for QuestaSim.
# ----------------------------------------------------------------------------

set SCRIPT_DIR     [file dirname [file normalize [info script]]]
set REPO           [file normalize "$SCRIPT_DIR/../../../../.."]
set SIM_QUESTA_DIR [pwd]
set IP_EXPORT_DIR  [file normalize "../../ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa"]
set IP_COMPILE_DO  "$IP_EXPORT_DIR/compile.do"

if {![file exists $IP_COMPILE_DO]} {
    puts "ERROR: $IP_COMPILE_DO not found. Run 'make ip' first to generate the PG047 IP."
    quit -code 1
}

source "$REPO/scripts/questa/xilinx_libs.tcl"
set XILINX_LIBS [get_xilinx_lib_dir]

if {![file exists work]} {
    vlib work
}

if {![file exists modelsim.ini]} {
    vmap mtiUvm       $::env(MODEL_TECH)/../uvm-1.2
    vmap unisim       $XILINX_LIBS/unisim
    vmap unimacro     $XILINX_LIBS/unimacro
    vmap unisims_ver  $XILINX_LIBS/unisims_ver
    vmap unimacro_ver $XILINX_LIBS/unimacro_ver
    vmap secureip     $XILINX_LIBS/secureip
    vmap xpm          $XILINX_LIBS/xpm
}

set bin_path $::env(MODEL_TECH)

file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$IP_EXPORT_DIR/modelsim.ini"
cd $IP_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
cd $SIM_QUESTA_DIR

vmap work                         work
vmap xil_defaultlib               "$IP_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap gig_ethernet_pcs_pma_v17_0_0 "$IP_EXPORT_DIR/questa_lib/msim/gig_ethernet_pcs_pma_v17_0_0"
vmap xpm                          "$IP_EXPORT_DIR/questa_lib/msim/xpm"
