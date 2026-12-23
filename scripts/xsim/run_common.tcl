# ----------------------------------------------------------------------------
# scripts/xsim/run_common.tcl
# Shared Vivado XSIM execution script for all UVM testbenches.
# ----------------------------------------------------------------------------

if {[file exists wave.tcl]} {
    source wave.tcl
}

log_wave -recursive *
run all
