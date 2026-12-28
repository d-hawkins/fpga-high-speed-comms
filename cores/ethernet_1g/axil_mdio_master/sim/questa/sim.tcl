set REPO [file normalize [exec git rev-parse --show-toplevel]]

set TESTS [list \
	mdio_master_smoke_test \
	mdio_master_rand_rw_test \
	mdio_master_clkdiv_test \
]

source "$REPO/scripts/questa/sim_default.tcl"
