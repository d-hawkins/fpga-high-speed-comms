REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= pg047_1000m_test
TESTS = pg047_1000m_test \
        pg047_100m_test \
        pg047_10m_test \
        pg047_err_inject_test \
        pg047_frame_stress_test \
        pg047_reconfig_speed_test

XELAB_ARGS  = -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0
IP_DEPS     = ../../ip/build/export_sim/pg047_sgmii_an_phy/xsim/vlog.prj
IP_STAMP    := .compile_ip_xilinx.done
EXTRA_CLEAN = .compile_ip_*.done

include $(REPO)/scripts/xsim/common.mk

.PHONY: ip ip_clean compile_ip

$(IP_DEPS):
	$(MAKE) ip

$(IP_STAMP): $(IP_DEPS)
	bash ./compile_ip_xilinx.sh
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

ip:
	$(MAKE) -C ../../ip

ip_clean:
	$(MAKE) -C ../../ip clean
