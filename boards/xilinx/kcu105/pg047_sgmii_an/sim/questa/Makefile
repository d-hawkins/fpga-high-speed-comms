REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= pg047_1000m_test
TESTS = pg047_1000m_test \
        pg047_100m_test \
        pg047_10m_test \
        pg047_err_inject_test \
        pg047_frame_stress_test \
        pg047_reconfig_speed_test

GLBL_TOP        = xil_defaultlib.glbl
VSIM_EXTRA_ARGS = +nowarnTFMPC -suppress 8683 \
                  -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0
IP_DEPS         = ../../ip/build/export_sim/pg047_sgmii_an_phy/questa/compile.do
IP_STAMP        := .compile_ip_xilinx.done
EXTRA_CLEAN     = questa_lib .compile_ip_*.done

include $(REPO)/scripts/questa/common.mk

.PHONY: ip ip_clean compile_ip

$(IP_DEPS):
	$(MAKE) ip

$(IP_STAMP): $(IP_DEPS)
	vsim -c -l compile_ip_xilinx.log -do "source compile_ip_xilinx.tcl; quit -f"
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

ip:
	$(MAKE) -C ../../ip

ip_clean:
	$(MAKE) -C ../../ip clean
