REPO := $(shell git rev-parse --show-toplevel)

ENABLE_AN ?= 1
TEST      ?= kcu105_smoke_test
TESTS     = kcu105_smoke_test \
            kcu105_rand_frame_test

EXTRA_TCL       = set ENABLE_AN $(ENABLE_AN);
LOG_SUFFIX      = _an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g
EXTRA_CLEAN     = dfx_runtime.txt

VIVADO_DIR = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_demo/vivado
CSV_AN1    = $(VIVADO_DIR)/build/an1/sim_files.csv

include $(REPO)/scripts/questa/common.mk

.PHONY: export_sim regress_an regress_fixed1g

$(CSV_AN1):
	$(MAKE) -C $(VIVADO_DIR) export_sim

export_sim: $(CSV_AN1)

$(BUILD_STAMP): $(CSV_AN1)

regress_an: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=1

regress_fixed1g: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=0
