set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	sgmii_an_link_test \
	sgmii_fixed_1g_test \
	sgmii_rand_frame_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
