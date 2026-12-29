# ==============================================================================
# Top-Level Repository Makefile (fpga-high-speed-comms)
# ==============================================================================

VIP_DIRS = \
	vips/axil_vip \
	vips/axi4_vip \
	vips/axis_vip \
	vips/mdio_vip \
	vips/gmii_vip \
	vips/sgmii_vip

BOARD_IP_DIRS = \
	boards/xilinx/kcu105/pg047_sgmii_an \
	boards/xilinx/kcu105/pg047_sgmii_fixed1g \
	boards/xilinx/kcu105/pg047_sgmii_demo \
	boards/xilinx/kcu105/pg047_sgmii_ddr4

DESIGN_DIRS = \
	$(BOARD_IP_DIRS) \
	cores/ethernet_1g/axil_mdio_master \
	cores/ethernet_1g/axis_gmii_bridge \
	cores/ethernet_1g/axis_sgmii_bridge \
	cores/ethernet_1g/axis_tunnel_framer \
	cores/ethernet_1g/axis_axi4_bridge

ALL_SIM_DIRS = $(VIP_DIRS) $(DESIGN_DIRS)

.PHONY: ip sw regress_questa regress_xsim regress clean distclean

# Generate all vendor IP cores
ip:
	@for d in $(BOARD_IP_DIRS); do \
		echo "=== Generating IP in $$d ==="; \
		$(MAKE) -C $$d/ip || exit 1; \
	done

# Build all host software utilities in board sw/ directories
sw:
	@for d in $(BOARD_IP_DIRS); do \
		if [ -f "$$d/sw/Makefile" ]; then \
			echo "=== Building host software in $$d/sw ==="; \
			$(MAKE) -C $$d/sw || exit 1; \
		fi; \
	done

# Run all UVM regressions in QuestaSim
regress_questa:
	@t_start=$$(date +%s); \
	for d in $(ALL_SIM_DIRS); do \
		if [ -f "$$d/sim/questa/Makefile" ]; then \
			echo "============================================================"; \
			echo "QuestaSim Regression: $$d"; \
			echo "============================================================"; \
			$(MAKE) -C $$d/sim/questa regress || exit 1; \
		fi; \
	done; \
	t_end=$$(date +%s); \
	echo "============================================================"; \
	echo "ALL QUESTASIM REGRESSIONS PASSED in $$((t_end - t_start))s"; \
	echo "============================================================"

# Run all UVM regressions in Vivado XSIM
regress_xsim:
	@t_start=$$(date +%s); \
	for d in $(ALL_SIM_DIRS); do \
		if [ -f "$$d/sim/xsim/Makefile" ]; then \
			echo "============================================================"; \
			echo "Vivado XSIM Regression: $$d"; \
			echo "============================================================"; \
			$(MAKE) -C $$d/sim/xsim regress || exit 1; \
		fi; \
	done; \
	t_end=$$(date +%s); \
	echo "============================================================"; \
	echo "ALL VIVADO XSIM REGRESSIONS PASSED in $$((t_end - t_start))s"; \
	echo "============================================================"

regress:
	@t_all_start=$$(date +%s); \
	$(MAKE) regress_questa || exit 1; \
	$(MAKE) regress_xsim   || exit 1; \
	t_all_end=$$(date +%s); \
	echo "============================================================"; \
	echo "ALL REGRESSIONS (QUESTA + XSIM) PASSED in $$((t_all_end - t_all_start))s"; \
	echo "============================================================"

# Remove all simulator temporary/build directories (keeps generated IP cores intact)
clean:
	@for d in $(ALL_SIM_DIRS); do \
		if [ -f "$$d/sim/questa/Makefile" ]; then $(MAKE) -C $$d/sim/questa clean; fi; \
		if [ -f "$$d/sim/xsim/Makefile" ];   then $(MAKE) -C $$d/sim/xsim clean; fi; \
	done
	@for d in $(BOARD_IP_DIRS); do \
		rm -f $$d/vivado/dfx_runtime.txt $$d/vivado/*.str; \
	done
	@if [ -d "docs" ]; then $(MAKE) -C docs clean; fi

# Remove simulator outputs AND generated Vivado IP / bitstream build directories
distclean: clean
	@for d in $(BOARD_IP_DIRS); do \
		if [ -f "$$d/ip/Makefile" ];     then $(MAKE) -C $$d/ip clean; fi; \
		if [ -f "$$d/vivado/Makefile" ]; then $(MAKE) -C $$d/vivado clean; fi; \
		if [ -f "$$d/sw/Makefile" ];     then $(MAKE) -C $$d/sw clean; fi; \
	done
