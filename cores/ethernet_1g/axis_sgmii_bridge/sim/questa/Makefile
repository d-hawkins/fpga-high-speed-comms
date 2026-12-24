REPO := $(shell git rev-parse --show-toplevel)

VENDOR    ?= xilinx
TEST      ?= axis_sgmii_smoke_test
ENABLE_AN ?= 1
TESTS      = axis_sgmii_smoke_test \
             axis_sgmii_size_sweep_test \
             axis_sgmii_backpressure_test \
             axis_sgmii_flow_ctrl_test \
             axis_sgmii_err_inject_test

ifeq ($(VENDOR),xilinx)
  PG047_DIR       = $(REPO)/boards/xilinx/kcu105
  IP_TCL          = compile_ip_xilinx.tcl
  GLBL_TOP        = xil_defaultlib.glbl
  VSIM_EXTRA_ARGS = -gENABLE_AN=$(ENABLE_AN) +nowarnTFMPC -suppress 8683 \
                    -L xil_defaultlib -L xil_fixed1g_lib -L gig_ethernet_pcs_pma_v17_0_0
  IP_DEPS         = $(PG047_DIR)/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/questa/compile.do \
                    $(PG047_DIR)/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/questa/compile.do
else ifeq ($(VENDOR),microchip)
  # Placeholder for future Microchip PolarFire / RTG4 SGMII LVDS IP
  IP_TCL          = compile_ip_microchip.tcl
  GLBL_TOP        = none
  VSIM_EXTRA_ARGS = -gENABLE_AN=$(ENABLE_AN)
  IP_DEPS         =
else
  $(error Unsupported VENDOR='$(VENDOR)'. Expected 'xilinx' or 'microchip')
endif

EXTRA_TCL       = set VENDOR $(VENDOR); set ENABLE_AN $(ENABLE_AN);
LOG_SUFFIX      = _$(VENDOR)_an$(ENABLE_AN)
REGRESS_TARGETS = regress_an regress_fixed1g
IP_STAMP        := .compile_ip_$(VENDOR).done
EXTRA_CLEAN     = .compile_ip_*.done

include $(REPO)/scripts/questa/common.mk

.PHONY: ip ip_clean compile_ip regress_an regress_fixed1g

$(IP_DEPS):
	$(MAKE) ip VENDOR=$(VENDOR)

$(IP_STAMP): $(IP_DEPS)
	vsim -c -l compile_ip_$(VENDOR).log -do "source $(IP_TCL); quit -f"
	@touch $(IP_STAMP)

compile_ip: $(IP_STAMP)

$(BUILD_STAMP): $(IP_STAMP)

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

regress_an: $(BUILD_STAMP)
	@rm -f *_$(VENDOR)_an1.log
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

regress_fixed1g: $(BUILD_STAMP)
	@rm -f *_$(VENDOR)_an0.log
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
