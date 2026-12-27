# ----------------------------------------------------------------------------
# export_bd_sim.tcl
# Generates system.bd in batch mode and exports QuestaSim & XSIM compile scripts.
# ----------------------------------------------------------------------------

set REPO       [file normalize [exec git rev-parse --show-toplevel]]
set DEMO_DIR   "$REPO/boards/xilinx/kcu105/pg047_sgmii_demo"
set BD_BUILD   [file normalize "bd_build"]
set PROJ_DIR   "$BD_BUILD/kcu105_bd_proj"
set EXPORT_DIR "$BD_BUILD/export_sim"

file mkdir $BD_BUILD
create_project -force kcu105_bd $PROJ_DIR -part xcku040-ffva1156-2-e
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]

source -notrace "$DEMO_DIR/vivado/system_bd.tcl"

export_simulation -of_objects [get_files system.bd] \
    -directory $EXPORT_DIR \
    -simulator questa \
    -export_source_files \
    -force

export_simulation -of_objects [get_files system.bd] \
    -directory $EXPORT_DIR \
    -simulator xsim \
    -use_ip_compiled_libs \
    -force

close_project
