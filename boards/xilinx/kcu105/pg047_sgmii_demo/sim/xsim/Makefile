REPO := $(shell git rev-parse --show-toplevel)

ENABLE_AN ?= 1
TEST      ?= kcu105_smoke_test
TESTS     = kcu105_smoke_test \
            kcu105_rand_frame_test

BD_LIBS = $(shell grep -hoE '\-L [a-zA-Z0-9_]+' bd_build/export_sim/system/xsim/xelab.bat bd_build/export_sim/system/xsim/system.sh 2>/dev/null | sort -u)

SNAPSHOT        = tb_top_an$(ENABLE_AN)_sim
XVLOG_ARGS      = -L xilinx_vip -L xil_bd_lib
XELAB_ARGS      = -generic_top "ENABLE_AN=$(ENABLE_AN)" \
                  -L xil_defaultlib -L xil_fixed1g_lib -L xil_bd_lib \
                  -L gig_ethernet_pcs_pma_v17_0_0 $(BD_LIBS)
LOG_SUFFIX      = _an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g

AN_IP_PRJ   = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/xsim/vlog.prj
FIX_IP_PRJ  = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim/vlog.prj
BD_EXPORT   = bd_build/export_sim/system/xsim/vlog.prj
IP_STAMP    := .compile_ip_xilinx.done
EXTRA_CLEAN = bd_build .compile_ip_*.done xsim.ini

include $(REPO)/scripts/xsim/common.mk

.PHONY: ip compile_ip regress_an regress_fixed1g

$(AN_IP_PRJ):
	$(MAKE) -C $(REPO)/boards/xilinx/kcu105/pg047_sgmii_an/ip

$(FIX_IP_PRJ):
	$(MAKE) -C $(REPO)/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip

$(BD_EXPORT): ../../vivado/system_bd.tcl ../export_bd_sim.tcl
	vivado -mode batch -notrace -source ../export_bd_sim.tcl -log export_bd_sim.log -journal export_bd_sim.jou

$(IP_STAMP): $(AN_IP_PRJ) $(FIX_IP_PRJ) $(BD_EXPORT)
	bash ./compile_ip_xilinx.sh
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

regress_an: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=1

regress_fixed1g: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=0
