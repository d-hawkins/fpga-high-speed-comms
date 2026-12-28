set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	axis_gmii_smoke_test \
	axis_gmii_size_sweep_test \
	axis_gmii_backpressure_test \
	axis_gmii_flow_ctrl_test \
	axis_gmii_err_inject_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
