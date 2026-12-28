REPO := $(shell git rev-parse --show-toplevel)

IP_DEPS     = ../../ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim/vlog.prj
EXTRA_CLEAN = xsim.ini

include $(REPO)/scripts/xsim/common.mk

.PHONY: ip ip_clean

$(IP_DEPS):
	$(MAKE) ip

$(BUILD_STAMP): $(IP_DEPS)

ip:
	$(MAKE) -C ../../ip

ip_clean:
	$(MAKE) -C ../../ip clean
