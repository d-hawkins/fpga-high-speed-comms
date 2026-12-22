TEST ?= axis_sgmii_smoke_test
ENABLE_AN ?= 1
TESTS = axis_sgmii_smoke_test axis_sgmii_size_sweep_test \
        axis_sgmii_backpressure_test axis_sgmii_flow_ctrl_test \
        axis_sgmii_err_inject_test

.PHONY: ip build gui sim regress_an regress_fixed1g regress clean ip_clean

ip:
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_an/ip/
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/

build:
	bash compile_ip.sh
	xvlog -sv -L uvm -L xpm -L xil_defaultlib \
		-i ../../../../../vips/axil_vip/agent \
		-i ../../../../../vips/axis_vip/agent \
		-i ../../../../../vips/mdio_vip/agent \
		-i ../../../../../vips/gmii_vip/agent \
		-i ../../../../../vips/sgmii_vip/agent \
		-i ../../../axis_gmii_bridge/tb \
		-i ../../tb \
		-f ../compile.f
	@printf -- "-generic_top ENABLE_AN=1\n" > xelab_an1.f
	@printf -- "-generic_top ENABLE_AN=0\n" > xelab_an0.f
	xelab -L uvm -L xpm -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0 \
		-L unisims_ver -L unimacro_ver -L secureip \
		-f xelab_an1.f \
		-timescale 1ns/1ps -debug typical tb_top xil_defaultlib.glbl -s tb_top_an1
	xelab -L uvm -L xpm -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0 \
		-L unisims_ver -L unimacro_ver -L secureip \
		-f xelab_an0.f \
		-timescale 1ns/1ps -debug typical tb_top xil_defaultlib.glbl -s tb_top_an0

gui: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	xsim tb_top_an$(ENABLE_AN) -f xsim_args.f -gui -tclbatch wave.tcl

sim: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	xsim tb_top_an$(ENABLE_AN) -f xsim_args.f -log $(TEST)_an$(ENABLE_AN).log -tclbatch run.tcl

regress_an: build
	@rm -f *_an1.log
	@for t in $(TESTS); do \
		echo "=== [ENABLE_AN=1] Running $$t ==="; \
		printf -- "-testplusarg UVM_TESTNAME=$$t\n" > xsim_args.f; \
		xsim tb_top_an1 -f xsim_args.f -log $${t}_an1.log -tclbatch run.tcl > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $${t}_an1.log; \
	done

regress_fixed1g: build
	@rm -f *_an0.log
	@for t in $(TESTS); do \
		echo "=== [ENABLE_AN=0] Running $$t ==="; \
		printf -- "-testplusarg UVM_TESTNAME=$$t\n" > xsim_args.f; \
		xsim tb_top_an0 -f xsim_args.f -log $${t}_an0.log -tclbatch run.tcl > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $${t}_an0.log; \
	done

regress: regress_an regress_fixed1g

clean:
	rm -rf xsim.dir *.jou *.log *.pb *.wdb *.f .Xil dfx_runtime.txt

ip_clean:
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_an/ip/ clean
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/ clean
