# ==============================================================================
# Top-Level Repository Makefile (fpga-high-speed-comms)
# ==============================================================================

VIP_DIRS = \
	vips/axil_vip \
	vips/axis_vip \
	vips/mdio_vip \
	vips/gmii_vip \
	vips/sgmii_vip

BOARD_IP_DIRS = \
	boards/xilinx/kcu105/pg047_sgmii_an \
	boards/xilinx/kcu105/pg047_sgmii_fixed1g

DESIGN_DIRS = \
	$(BOARD_IP_DIRS) \
	cores/ethernet_1g/axis_gmii_bridge \
	cores/ethernet_1g/axis_sgmii_bridge

ALL_SIM_DIRS = $(VIP_DIRS) $(DESIGN_DIRS)

.PHONY: ip regress_questa regress_xsim regress clean distclean

# Generate all vendor IP cores
ip:
	@for d in $(BOARD_IP_DIRS); do \
		echo "=== Generating IP in $$d ==="; \
		$(MAKE) -C $$d/sim/questa ip; \
	done

# Run all UVM regressions in QuestaSim
regress_questa:
	@for d in $(ALL_SIM_DIRS); do \
		echo "============================================================"; \
		echo "QuestaSim Regression: $$d"; \
		echo "============================================================"; \
		$(MAKE) -C $$d/sim/questa regress; \
	done

# Run all UVM regressions in Vivado XSIM
regress_xsim:
	@for d in $(ALL_SIM_DIRS); do \
		echo "============================================================"; \
		echo "Vivado XSIM Regression: $$d"; \
		echo "============================================================"; \
		$(MAKE) -C $$d/sim/xsim regress; \
	done

regress: regress_questa regress_xsim

# Remove all simulator temporary/build directories (keeps generated IP cores intact)
clean:
	@for d in $(ALL_SIM_DIRS); do \
		if [ -d "$$d/sim/questa" ]; then $(MAKE) -C $$d/sim/questa clean; fi; \
		if [ -d "$$d/sim/xsim" ];   then $(MAKE) -C $$d/sim/xsim clean; fi; \
	done
	@if [ -d "docs" ]; then $(MAKE) -C docs clean; fi

# Remove simulator outputs AND generated Vivado IP build directories
distclean: clean
	@for d in $(BOARD_IP_DIRS); do \
		rm -rf $$d/ip/build; \
	done
