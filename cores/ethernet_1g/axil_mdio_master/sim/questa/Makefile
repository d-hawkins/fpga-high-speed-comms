REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= axil_mdio_full_reg_test
TESTS = axil_mdio_reg_smoke_test \
        axil_mdio_c22_test \
        axil_mdio_c45_test \
        axil_mdio_phy_irq_test \
        axil_mdio_no_ack_test \
        axil_mdio_full_reg_test

include $(REPO)/scripts/questa/common.mk
