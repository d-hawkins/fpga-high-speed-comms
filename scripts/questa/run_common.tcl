# ----------------------------------------------------------------------------
# scripts/questa/run_common.tcl
# Shared QuestaSim compile & run script for all UVM testbenches.
# ----------------------------------------------------------------------------

set SCRIPT_DIR [file dirname [file normalize [info script]]]
set REPO       [file normalize "$SCRIPT_DIR/../.."]

if {![info exists VERBOSITY]}       { set VERBOSITY "UVM_MEDIUM" }
if {![info exists VLOG_ARGS]}       { set VLOG_ARGS "" }
if {![info exists VSIM_EXTRA_ARGS]} { set VSIM_EXTRA_ARGS "" }
if {![info exists GLBL_TOP]}        { set GLBL_TOP "work.glbl" }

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

# Compile phase (executed when COMPILE_ONLY == 1)
if {[info exists COMPILE_ONLY] && $COMPILE_ONLY} {
    if {$GLBL_TOP eq "work.glbl"} {
        eval vlog -sv -timescale 1ns/1ps $VLOG_ARGS \
            "\"$::XILINX_VIVADO/data/verilog/src/glbl.v\"" \
            -f ../compile.f
    } else {
        eval vlog -sv -timescale 1ns/1ps $VLOG_ARGS -f ../compile.f
    }
    return
}

if {![info exists TEST_NAME]} {
    error "Error: TEST_NAME must be set before sourcing run_common.tcl!"
}

if {$GLBL_TOP eq "none"} {
    set GLBL_ARG ""
} else {
    set GLBL_ARG $GLBL_TOP
}

eval vsim -voptargs=+acc +UVM_TESTNAME=$TEST_NAME +UVM_VERBOSITY=$VERBOSITY \
    $VSIM_EXTRA_ARGS \
    -L unisims_ver -L unimacro_ver -L secureip -L xpm \
    work.tb_top $GLBL_ARG

if {[batch_mode] == 0} {
    if {[file exists wave.do]} {
        do wave.do
    }
    onfinish stop
} else {
    onfinish exit
}

run -all
