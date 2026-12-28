# ==============================================================================
# boards/xilinx/kcu105/pg047_sgmii_an/ip/gen_ip.tcl
# AMD/Xilinx PG047 (gig_ethernet_pcs_pma) IP creation script for KCU105
# Synchronous LVDS, SGMII MAC Mode, 10/100/1000 Mbps, 625 MHz RefClk, Auto-Negotiation & MDIO enabled
# ==============================================================================

set script_dir [file dirname [file normalize [info script]]]
set build_dir  [file join $script_dir "build"]
set proj_dir   [file join $build_dir "kcu105_pg047_proj"]
set export_dir [file join $build_dir "export_sim"]
set ip_name    "pg047_sgmii_an_phy"
set part_name  "xcku040-ffva1156-2-e"

# Create standalone project only when not already inside a parent Vivado project
set need_close_project 0
if {[llength [get_projects -quiet]] == 0} {
    file mkdir $build_dir
    create_project -force kcu105_pg047 $proj_dir -part $part_name
    set_property target_language Verilog [current_project]
    set_property simulator_language Mixed [current_project]
    set_property board_part "" [current_project]
    set need_close_project 1
}

# Instantiate 1G/2.5G Ethernet PCS/PMA or SGMII (PG047)
create_ip -name gig_ethernet_pcs_pma -vendor xilinx.com -library ip -module_name $ip_name

set_property -dict [list \
    CONFIG.Standard                     {SGMII} \
    CONFIG.Physical_Interface           {LVDS} \
    CONFIG.SGMII_Mode                   {10_100_1000} \
    CONFIG.SGMII_PHY_Mode               {false} \
    CONFIG.Management_Interface         {true} \
    CONFIG.Auto_Negotiation             {true} \
    CONFIG.SupportLevel                 {Include_Shared_Logic_in_Core} \
    CONFIG.LvdsRefClk                   {625} \
    CONFIG.EnableAsyncSGMII             {false} \
] [get_ips $ip_name]

generate_target all [get_ips $ip_name]

if {$need_close_project} {
    export_ip_user_files -of_objects [get_ips $ip_name] -sync -force

    # Write simulation files CSV for QuestaSim
    set repo_root [file normalize [exec git rev-parse --show-toplevel]]
    source [file join $repo_root "scripts/vivado/vivado.tcl"]
    write_sim_files_csv [file join $build_dir "sim_files.csv"]

    # Export simulation scripts for XSIM
    export_simulation -of_objects [get_ips $ip_name] \
        -directory $export_dir \
        -simulator xsim \
        -use_ip_compiled_libs \
        -force

    puts "INFO: Generated $ip_name, sim_files.csv, and exported simulation scripts to $export_dir"
    close_project
} else {
    puts "INFO: Added $ip_name to active project [current_project]"
}
