REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= sgmii_single_frame_test
TESTS = sgmii_single_frame_test \
        sgmii_no_an_test \
        sgmii_rand_frame_test \
        sgmii_100m_rand_test

include $(REPO)/scripts/questa/common.mk
