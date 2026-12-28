set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	axil_single_rw_test \
	axil_wstrb_test \
	axil_rand_rw_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
