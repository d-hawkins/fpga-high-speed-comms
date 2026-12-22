# designs/pg047_sgmii_fixed1g/sim/questa/compile_ip.do
set SIM_QUESTA_DIR [pwd]
set IP_EXPORT_DIR  [file normalize "../../ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa"]
set IP_COMPILE_DO  "$IP_EXPORT_DIR/compile.do"

if {![file exists $IP_COMPILE_DO]} {
    puts "ERROR: $IP_COMPILE_DO not found. Run 'make ip' first to generate the PG047 IP."
    quit -code 1
}

# Vivado 2025.2 exported compile.do expects bin_path to point to QuestaSim's bin directory
set bin_path $::env(MODEL_TECH)

# Copy local modelsim.ini into IP_EXPORT_DIR so Vivado's vmap commands update it
file copy -force "$SIM_QUESTA_DIR/modelsim.ini" "$IP_EXPORT_DIR/modelsim.ini"

# The Vivado-generated script uses relative paths
cd $IP_EXPORT_DIR

# The Vivado-generated script does not create the directory
file mkdir questa_lib/msim
do compile.do

# Copy updated modelsim.ini (with xpm, gig_ethernet_pcs_pma_v17_0_0, xil_defaultlib mappings) back
file copy -force "$IP_EXPORT_DIR/modelsim.ini" "$SIM_QUESTA_DIR/modelsim.ini"
cd $SIM_QUESTA_DIR

# Restore local work mapping so VIPs and testbench compile into sim/questa/work
vmap work work
vmap xil_defaultlib               "$IP_EXPORT_DIR/questa_lib/msim/xil_defaultlib"
vmap gig_ethernet_pcs_pma_v17_0_0 "$IP_EXPORT_DIR/questa_lib/msim/gig_ethernet_pcs_pma_v17_0_0"
vmap xpm                          "$IP_EXPORT_DIR/questa_lib/msim/xpm"
