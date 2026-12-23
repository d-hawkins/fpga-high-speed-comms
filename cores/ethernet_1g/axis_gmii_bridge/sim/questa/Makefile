REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= axis_gmii_smoke_test
TESTS = axis_gmii_smoke_test \
        axis_gmii_size_sweep_test \
        axis_gmii_backpressure_test \
        axis_gmii_flow_ctrl_test \
        axis_gmii_err_inject_test

include $(REPO)/scripts/questa/common.mk
