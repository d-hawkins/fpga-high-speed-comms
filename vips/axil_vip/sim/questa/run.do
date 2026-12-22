# QuestaSim 2023.4 UVM 1.2 Simulation Script
# Usage from Questa Tcl console:
#   do run.do axil_single_rw_test
# Usage from batch CLI:
#   vsim -c -do "do run.do axil_rand_rw_test; quit -f"

if { $argc > 0 } {
    set TEST_NAME $1
} else {
    set TEST_NAME "axil_single_rw_test"
}

# Create work library and map mtiUvm to precompiled UVM 1.2 locally
if { ![file exists work] } {
    vlib work
}
set uvm_path [file normalize "$::env(MODEL_TECH)/../uvm-1.2"]
vmap mtiUvm $uvm_path

# Compile Agent and Testbench
vlog -sv -timescale 1ns/1ps +incdir+../../agent +incdir+../../tb -f ../compile.f

# Elaborate & Load Simulation
vsim -voptargs=+acc work.tb_top +UVM_TESTNAME=$TEST_NAME +UVM_VERBOSITY=UVM_LOW

# Load waveforms if running in GUI mode
if { ![batch_mode] } {
    if { [file exists wave.do] } {
        do wave.do
    } else {
        add wave -r /tb_top/u_axil_if/*
    }
}

# Run simulation
run -all

if { ![batch_mode] } {
    wave zoom full
}
