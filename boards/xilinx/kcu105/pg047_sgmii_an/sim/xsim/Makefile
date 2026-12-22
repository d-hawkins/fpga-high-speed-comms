TEST ?= pg047_1000m_test
SNAPSHOT ?= tb_top_sim
TESTS = pg047_1000m_test pg047_100m_test pg047_10m_test \
        pg047_err_inject_test pg047_frame_stress_test pg047_reconfig_speed_test

.PHONY: ip build gui sim regress clean ip_clean

ip:
	vivado -mode batch -source ../../ip/gen_ip.tcl -log vivado_ip.log -journal vivado_ip.jou

build:
	bash compile_ip.sh
	xvlog -sv -L uvm \
		-i ../../../../../../vips/mdio_vip/agent \
		-i ../../../../../../vips/gmii_vip/agent \
		-i ../../../../../../vips/sgmii_vip/agent \
		-i ../../tb \
		-f ../compile.f
	xelab -L uvm -L xil_defaultlib -L gig_ethernet_pcs_pma_v17_0_0 \
		-L unisims_ver -L unimacro_ver -L secureip -L xpm \
		-timescale 1ns/1ps -debug typical tb_top xil_defaultlib.glbl -s $(SNAPSHOT)

gui: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	xsim $(SNAPSHOT) -f xsim_args.f -gui -tclbatch wave.tcl

sim: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	xsim $(SNAPSHOT) -f xsim_args.f -log $(TEST).log -tclbatch run.tcl

regress: build
	@rm -f *.log
	@for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		printf -- "-testplusarg UVM_TESTNAME=$$t\n" > xsim_args.f; \
		xsim $(SNAPSHOT) -f xsim_args.f -log $$t.log -tclbatch run.tcl > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $$t.log; \
	done

clean:
	rm -rf xsim.dir *.jou *.log *.pb *.wdb *.f .Xil dfx_runtime.txt

ip_clean:
	rm -rf ../../ip/build
