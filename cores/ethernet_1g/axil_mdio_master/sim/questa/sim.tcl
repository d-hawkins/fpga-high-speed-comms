set REPO [file normalize [exec git rev-parse --show-toplevel]]
source "$REPO/scripts/questa/sim_default.tcl"
