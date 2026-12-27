REPO := $(shell git rev-parse --show-toplevel)

ENABLE_AN ?= 1
TEST      ?= kcu105_smoke_test
TESTS     = kcu105_smoke_test \
            kcu105_rand_frame_test

BD_LIBS = $(shell awk '/vlib questa_lib\/msim\// {sub("questa_lib/msim/", "", $$2); if ($$2 != "xil_defaultlib") print "-L " $$2}' bd_build/export_sim/system/questa/compile.do 2>/dev/null | sort -u)

GLBL_TOP        = xil_defaultlib.glbl
VLOG_ARGS       = -L xilinx_vip -L xil_bd_lib
VSIM_EXTRA_ARGS = -g/tb_top/ENABLE_AN=$(ENABLE_AN) \
                  +nowarnTFMPC -suppress 3015 -suppress 8683 \
                  -suppress 10016 -suppress 10017 -suppress 13361 \
                  -L xil_defaultlib -L xil_fixed1g_lib -L xil_bd_lib \
                  -L gig_ethernet_pcs_pma_v17_0_0 -L xilinx_vip $(BD_LIBS)
LOG_SUFFIX      = _an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g

AN_IP_DO    = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/questa/compile.do
FIX_IP_DO   = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa/compile.do
BD_EXPORT   = bd_build/export_sim/system/questa/compile.do
IP_STAMP    := .compile_ip_xilinx.done
EXTRA_CLEAN = questa_lib bd_build .compile_ip_*.done dfx_runtime.txt

include $(REPO)/scripts/questa/common.mk

.PHONY: ip compile_ip regress_an regress_fixed1g

$(AN_IP_DO):
	$(MAKE) -C $(REPO)/boards/xilinx/kcu105/pg047_sgmii_an/ip

$(FIX_IP_DO):
	$(MAKE) -C $(REPO)/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip

$(BD_EXPORT): ../../vivado/system_bd.tcl ../export_bd_sim.tcl
	vivado -mode batch -notrace -source ../export_bd_sim.tcl -log export_bd_sim.log -journal export_bd_sim.jou

$(IP_STAMP): $(AN_IP_DO) $(FIX_IP_DO) $(BD_EXPORT)
	vsim -c -l compile_ip_xilinx.log -do "source compile_ip_xilinx.tcl; quit -f"
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

regress_an: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=1

regress_fixed1g: $(BUILD_STAMP)
	$(MAKE) regress_default ENABLE_AN=0
