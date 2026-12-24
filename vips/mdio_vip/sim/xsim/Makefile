REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= mdio_c22_single_test
TESTS = mdio_c22_single_test \
        mdio_c45_single_test \
        mdio_c22_rand_test \
        mdio_c45_rand_test

include $(REPO)/scripts/xsim/common.mk
