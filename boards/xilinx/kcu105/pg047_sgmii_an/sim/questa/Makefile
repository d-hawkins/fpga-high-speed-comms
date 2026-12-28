REPO := $(shell git rev-parse --show-toplevel)

TEST  ?= pg047_1000m_test
TESTS = pg047_1000m_test \
        pg047_100m_test \
        pg047_10m_test \
        pg047_err_inject_test \
        pg047_frame_stress_test \
        pg047_reconfig_speed_test

IP_DIR = $(REPO)/boards/xilinx/kcu105/pg047_sgmii_an/ip
CSV_IP = $(IP_DIR)/build/sim_files.csv

include $(REPO)/scripts/questa/common.mk

.PHONY: ip ip_clean

$(CSV_IP):
	$(MAKE) ip

$(BUILD_STAMP): $(CSV_IP)

ip:
	$(MAKE) -C ../../ip

ip_clean:
	$(MAKE) -C ../../ip clean

