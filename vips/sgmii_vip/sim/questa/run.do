if {![info exists TEST_NAME]} {
    if {[info exists 1] && $1 ne ""} {
        set TEST_NAME $1
    } else {
        set TEST_NAME "sgmii_single_frame_test"
    }
}

if {![file exists work]} {
    vlib work
}

if {![file exists modelsim.ini]} {
    vmap mtiUvm $::env(MODEL_TECH)/../uvm-1.2
}

vlog -sv -timescale 1ns/1ps +incdir+../../agent +incdir+../../tb -f ../compile.f

vsim -voptargs=+acc +UVM_TESTNAME=$TEST_NAME work.tb_top

if {[batch_mode] == 0} {
    if {[file exists wave.do]} {
        do wave.do
    }
    onfinish stop
} else {
    onfinish exit
}

run -all
