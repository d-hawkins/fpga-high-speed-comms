if {![info exists TEST_NAME]} {
    if {[info exists 1] && $1 ne ""} {
        set TEST_NAME $1
    } else {
        set TEST_NAME "axis_sgmii_smoke_test"
    }
}

if {![info exists ENABLE_AN]} {
    set ENABLE_AN 1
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

do compile_ip.do

vlog -sv -timescale 1ns/1ps -f ../compile.f

vsim -voptargs=+acc -gENABLE_AN=$ENABLE_AN +UVM_TESTNAME=$TEST_NAME \
    +nowarnTFMPC -suppress 8683 \
    -L xil_defaultlib -L xil_fixed1g_lib -L gig_ethernet_pcs_pma_v17_0_0 \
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
