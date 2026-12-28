set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	axis_single_pkt_test \
	axis_backpressure_test \
	axis_rand_stream_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
