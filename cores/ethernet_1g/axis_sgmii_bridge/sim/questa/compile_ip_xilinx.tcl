# ----------------------------------------------------------------------------
# compile_ip_xilinx.tcl
# Compiles and maps Xilinx KCU105 PG047 SGMII AN and Fixed-1G IP libraries.
# ----------------------------------------------------------------------------

set SCRIPT_DIR     [file dirname [file normalize [info script]]]
set REPO           [file normalize "$SCRIPT_DIR/../../../../.."]
set SIM_QUESTA_DIR [pwd]
set AN_EXPORT_DIR  [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/questa"]
set FIX_EXPORT_DIR [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa"]

foreach d [list $AN_EXPORT_DIR $FIX_EXPORT_DIR] {
    if {![file exists "$d/compile.do"]} {
        puts "ERROR: $d/compile.do not found. Run 'make ip VENDOR=xilinx' first to generate both PG047 IPs."
        quit -code 1
    }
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

# 1. Compile pg047_sgmii_an_phy into its own export_sim library
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$AN_EXPORT_DIR/modelsim.ini"
cd $AN_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
cd $SIM_QUESTA_DIR

# 2. Compile pg047_sgmii_fixed1g_phy into its own export_sim library
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$FIX_EXPORT_DIR/modelsim.ini"
cd $FIX_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
cd $SIM_QUESTA_DIR

# Map both IP libraries distinctly into local modelsim.ini
vmap work                         work
vmap xil_defaultlib               "$AN_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap xil_fixed1g_lib              "$FIX_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap gig_ethernet_pcs_pma_v17_0_0 "$AN_EXPORT_DIR/questa_lib/msim/gig_ethernet_pcs_pma_v17_0_0"
vmap xpm                          "$AN_EXPORT_DIR/questa_lib/msim/xpm"
