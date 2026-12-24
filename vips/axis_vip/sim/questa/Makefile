REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= axis_single_pkt_test
TESTS = axis_single_pkt_test \
        axis_rand_pkt_test \
        axis_free_running_rdy_test

include $(REPO)/scripts/questa/common.mk
