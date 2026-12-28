set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	mdio_single_rw_test \
	mdio_multi_phy_test \
	mdio_rand_rw_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
