if {![info exists TEST_NAME]} {
    if {[info exists 1] && $1 ne ""} {
        set TEST_NAME $1
    } else {
        set TEST_NAME "pg047_1000m_test"
    }
}

source xilinx_libs.tcl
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

# 1. Compile PG047 IP sources + glbl.v
do compile_ip.do

# 2. Compile reusable VIPs + PG047 testbench (agent +incdir+ not required)
vlog -sv -timescale 1ns/1ps -f ../compile.f

# 3. Launch simulation with xil_defaultlib.glbl
# * The PG047 IP core generates warnings:
#   - TFMPC 'Missing Verilog connection for format VHDL port'
#   - 8683 'has no driver'
vsim -voptargs=+acc +UVM_TESTNAME=$TEST_NAME \
    +nowarnTFMPC -suppress 8683 \
    -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0 \
    -L unisims_ver -L unimacro_ver -L secureip -L xpm \
    work.tb_top xil_defaultlib.glbl

if {[batch_mode] == 0} {
    if {[file exists wave.do]} {
        do wave.do
    }
    onfinish stop
} else {
    onfinish exit
}

run -all
