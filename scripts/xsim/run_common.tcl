# ----------------------------------------------------------------------------
# scripts/xsim/run_common.tcl
# Shared Vivado XSIM execution script for all UVM testbenches.
# ----------------------------------------------------------------------------

set gui_mode 0
if {[file exists xsim_args.f]} {
    set fp [open xsim_args.f r]
    set content [read $fp]
    close $fp
    if {[string match "*GUI_MODE=1*" $content]} {
        set gui_mode 1
    }
}

if {$gui_mode} {
    if {[file exists wave.tcl]} {
        source wave.tcl
    }
    log_wave -recursive *
}

run all
