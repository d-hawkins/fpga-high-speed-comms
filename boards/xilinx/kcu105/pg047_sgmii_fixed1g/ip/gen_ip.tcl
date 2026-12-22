# ==============================================================================
# Vivado Batch Tcl Script: Generate Xilinx PG047 (gig_ethernet_pcs_pma) IP
# Target Device : Xilinx Kintex UltraScale KCU105 (xcku040-ffva1156-2-e)
# Configuration : 1000 Mbps Fixed-Speed SGMII over LVDS (No AN, No MDIO)
# ==============================================================================

set script_dir [file dirname [file normalize [info script]]]
set build_dir  [file join $script_dir "build"]
set proj_dir   [file join $build_dir "kcu105_pg047_proj"]
set export_dir [file join $build_dir "export_sim"]
set ip_name    "pg047_sgmii_fixed1g_phy"

file mkdir $build_dir

create_project -force kcu105_pg047 $proj_dir -part xcku040-ffva1156-2-e
set_property target_language Verilog [current_project]

# Instantiate 1G/2.5G Ethernet PCS/PMA or SGMII (PG047)
create_ip -name gig_ethernet_pcs_pma -vendor xilinx.com -library ip -module_name $ip_name

set_property -dict [list \
  CONFIG.Standard               {SGMII} \
  CONFIG.Physical_Interface     {LVDS} \
  CONFIG.SupportLevel           {Include_Shared_Logic_in_Core} \
  CONFIG.Management_Interface   {false} \
  CONFIG.Auto_Negotiation       {false} \
  CONFIG.SGMII_PHY_Mode         {false} \
  CONFIG.LvdsRefClk             {625} \
  CONFIG.EnableAsyncSGMII       {false} \
] [get_ips $ip_name]

generate_target all [get_ips $ip_name]
export_ip_user_files -of_objects [get_ips $ip_name] -sync -force

# Export simulator compile filelists for QuestaSim and XSIM
export_simulation -of_objects [get_ips $ip_name] \
    -directory $export_dir \
    -simulator questa \
    -export_source_files \
    -force

export_simulation -of_objects [get_ips $ip_name] \
    -directory $export_dir \
    -simulator xsim \
    -use_ip_compiled_libs \
    -force

puts "INFO: PG047 Fixed-1G IP generation and simulation export completed in $build_dir"
close_project
exit
