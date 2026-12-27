# ----------------------------------------------------------------------------
# compile_ip_xilinx.tcl
# Compiles and maps PG047 IPs and system.bd libraries for QuestaSim.
# ----------------------------------------------------------------------------

onerror {quit -code 1}

set REPO           [file normalize [exec git rev-parse --show-toplevel]]
set SIM_QUESTA_DIR [pwd]
set AN_EXPORT_DIR  [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/questa"]
set FIX_EXPORT_DIR [file normalize "$REPO/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa"]
set BD_EXPORT_DIR  [file normalize "bd_build/export_sim/system/questa"]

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

# 1. Compile PG047 AN IP
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$AN_EXPORT_DIR/modelsim.ini"
cd $AN_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
cd $SIM_QUESTA_DIR

# 2. Compile PG047 Fixed-1G IP
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$FIX_EXPORT_DIR/modelsim.ini"
cd $FIX_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
cd $SIM_QUESTA_DIR

# 3. Compile system.bd (JTAG-AXI, AXI VIP, SmartConnect, GPIO, Firewall, Clock Converter)
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$BD_EXPORT_DIR/modelsim.ini"
cd $BD_EXPORT_DIR
file mkdir questa_lib/msim
do compile.do
file copy -force "$BD_EXPORT_DIR/modelsim.ini" "$SIM_QUESTA_DIR/modelsim.ini"
cd $SIM_QUESTA_DIR

# Rewrite relative questa_lib/msim paths written by Vivado compile.do to absolute paths
set fp [open "$SIM_QUESTA_DIR/modelsim.ini" r]
set ini_data [read $fp]
close $fp
set ini_data [string map [list "questa_lib/msim" "$BD_EXPORT_DIR/questa_lib/msim"] $ini_data]
set fp [open "$SIM_QUESTA_DIR/modelsim.ini" w]
puts -nonewline $fp $ini_data
close $fp

# Map work and distinct PG047 + Block Design libraries
vmap work                         work
vmap xil_defaultlib               "$AN_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap xil_fixed1g_lib              "$FIX_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap xil_bd_lib                   "$BD_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap gig_ethernet_pcs_pma_v17_0_0 "$AN_EXPORT_DIR/questa_lib/msim/gig_ethernet_pcs_pma_v17_0_0"
vmap xpm                          "$BD_EXPORT_DIR/questa_lib/msim/xpm"
