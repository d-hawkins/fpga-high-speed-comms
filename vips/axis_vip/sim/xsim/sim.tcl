set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/xsim/sim_default.tcl"
