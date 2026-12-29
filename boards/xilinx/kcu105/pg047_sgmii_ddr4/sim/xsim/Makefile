REPO := $(shell git rev-parse --show-toplevel)

ENABLE_AN ?= 1

VIVADO_DIR  = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_ddr4/vivado
AN1_EXPORT  = $(VIVADO_DIR)/build/an1/export_sim/system/xsim/vlog.prj
AN0_EXPORT  = $(VIVADO_DIR)/build/an0/export_sim/pg047_sgmii_fixed1g_phy/xsim/vlog.prj

SNAPSHOT        = tb_top_an$(ENABLE_AN)_sim
EXTRA_TCL       = set ENABLE_AN $(ENABLE_AN);
LOG_SUFFIX      = _an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g
EXTRA_CLEAN     = xsim.ini

include $(REPO)/scripts/xsim/common.mk

.PHONY: export_sim regress_an regress_fixed1g

$(AN1_EXPORT) $(AN0_EXPORT):
	$(MAKE) -C $(VIVADO_DIR) export_sim

export_sim: $(AN1_EXPORT) $(AN0_EXPORT)

$(BUILD_STAMP): $(AN1_EXPORT) $(AN0_EXPORT)

regress_an: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=1

regress_fixed1g: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=0
