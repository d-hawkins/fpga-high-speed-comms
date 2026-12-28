REPO := $(shell git rev-parse --show-toplevel)

ENABLE_AN ?= 1
TEST      ?= kcu105_smoke_test
TESTS     = kcu105_smoke_test \
            kcu105_rand_frame_test

VIVADO_DIR  = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_demo/vivado
AN1_EXPORT  = $(VIVADO_DIR)/build/an1/export_sim/system/xsim/vlog.prj
AN0_EXPORT  = $(VIVADO_DIR)/build/an0/export_sim/pg047_sgmii_fixed1g_phy/xsim/vlog.prj

BD_LIBS = $(shell grep -hoE '\-L [a-zA-Z0-9_]+' $(VIVADO_DIR)/build/an1/export_sim/system/xsim/xelab.bat $(VIVADO_DIR)/build/an1/export_sim/system/xsim/system.sh 2>/dev/null | sort -u)

SNAPSHOT        = tb_top_an$(ENABLE_AN)_sim
XVLOG_ARGS      = -L xilinx_vip -L xil_bd_lib
XELAB_ARGS      = -generic_top "ENABLE_AN=$(ENABLE_AN)" \
                  -L xil_defaultlib -L xil_fixed1g_lib -L xil_bd_lib \
                  -L gig_ethernet_pcs_pma_v17_0_0 $(BD_LIBS)
LOG_SUFFIX      = _an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g

IP_STAMP    := .compile_ip_xilinx.done
EXTRA_CLEAN = .compile_ip_*.done xsim.ini

include $(REPO)/scripts/xsim/common.mk

.PHONY: export_sim compile_ip regress_an regress_fixed1g

$(AN1_EXPORT) $(AN0_EXPORT):
	$(MAKE) -C $(VIVADO_DIR) export_sim

export_sim: $(AN1_EXPORT) $(AN0_EXPORT)

$(IP_STAMP): $(AN1_EXPORT) $(AN0_EXPORT)
	bash ./compile_ip_xilinx.sh
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

regress_an: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=1

regress_fixed1g: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=0
