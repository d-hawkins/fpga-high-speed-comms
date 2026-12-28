set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	gmii_single_frame_test \
	gmii_size_sweep_test \
	gmii_rand_frame_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
