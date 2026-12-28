REPO := $(shell git rev-parse --show-toplevel)

VENDOR    ?= xilinx
ENABLE_AN ?= 1

ifeq ($(VENDOR),xilinx)
  PG047_DIR = $(REPO)/boards/xilinx/kcu105
  IP_DEPS   = $(PG047_DIR)/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/xsim/vlog.prj \
              $(PG047_DIR)/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim/vlog.prj
else ifeq ($(VENDOR),microchip)
  IP_DEPS   =
else
  $(error Unsupported VENDOR='$(VENDOR)'. Expected 'xilinx' or 'microchip')
endif

SNAPSHOT        = tb_top_$(VENDOR)_an$(ENABLE_AN)_sim
EXTRA_TCL       = set VENDOR $(VENDOR); set ENABLE_AN $(ENABLE_AN);
LOG_SUFFIX      = _$(VENDOR)_an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g
EXTRA_CLEAN     = xsim.ini

include $(REPO)/scripts/xsim/common.mk

.PHONY: ip ip_clean regress_an regress_fixed1g

$(IP_DEPS):
	$(MAKE) ip VENDOR=$(VENDOR)

$(BUILD_STAMP): $(IP_DEPS)

ip:
ifeq ($(VENDOR),xilinx)
	$(MAKE) -C $(PG047_DIR)/pg047_sgmii_an/ip/
	$(MAKE) -C $(PG047_DIR)/pg047_sgmii_fixed1g/ip/
else
	@echo "No IP build rule defined yet for VENDOR=$(VENDOR)"
endif

ip_clean:
ifeq ($(VENDOR),xilinx)
	$(MAKE) -C $(PG047_DIR)/pg047_sgmii_an/ip/ clean
	$(MAKE) -C $(PG047_DIR)/pg047_sgmii_fixed1g/ip/ clean
else
	@echo "No IP clean rule defined yet for VENDOR=$(VENDOR)"
endif

regress_an:
	@$(MAKE) build VENDOR=$(VENDOR) ENABLE_AN=1
	@for t in $(TESTS); do rm -f $${t}_$(VENDOR)_an1.log; done
	@status=0; \
	for t in $(TESTS); do \
		t0=$$(date +%s); \
		echo "=== [VENDOR=$(VENDOR) ENABLE_AN=1] Running $$t ==="; \
		$(MAKE) sim TEST=$$t VENDOR=$(VENDOR) ENABLE_AN=1 > /dev/null; \
		t1=$$(date +%s); \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $${t}_$(VENDOR)_an1.log; \
		echo "Elapsed: $$((t1 - t0))s"; \
		if ! grep -q "UVM_ERROR :    0" $${t}_$(VENDOR)_an1.log || ! grep -q "UVM_FATAL :    0" $${t}_$(VENDOR)_an1.log; then \
			echo "FAIL: $$t (VENDOR=$(VENDOR) ENABLE_AN=1)"; \
			status=1; \
		fi; \
	done; \
	exit $$status

regress_fixed1g:
	@$(MAKE) build VENDOR=$(VENDOR) ENABLE_AN=0
	@for t in $(TESTS); do rm -f $${t}_$(VENDOR)_an0.log; done
	@status=0; \
	for t in $(TESTS); do \
		t0=$$(date +%s); \
		echo "=== [VENDOR=$(VENDOR) ENABLE_AN=0] Running $$t ==="; \
		$(MAKE) sim TEST=$$t VENDOR=$(VENDOR) ENABLE_AN=0 > /dev/null; \
		t1=$$(date +%s); \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $${t}_$(VENDOR)_an0.log; \
		echo "Elapsed: $$((t1 - t0))s"; \
		if ! grep -q "UVM_ERROR :    0" $${t}_$(VENDOR)_an0.log || ! grep -q "UVM_FATAL :    0" $${t}_$(VENDOR)_an0.log; then \
			echo "FAIL: $$t (VENDOR=$(VENDOR) ENABLE_AN=0)"; \
			status=1; \
		fi; \
	done; \
	exit $$status
