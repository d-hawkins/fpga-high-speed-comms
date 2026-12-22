TEST ?= sgmii_single_frame_test
SNAPSHOT ?= tb_top_sim
TESTS = sgmii_single_frame_test sgmii_no_an_test sgmii_rand_frame_test sgmii_100m_rand_test

.PHONY: build gui sim regress clean

build:
	xvlog -sv -L uvm -i ../../agent -i ../../tb -f ../compile.f
	xelab -L uvm -timescale 1ns/1ps -debug typical tb_top -s $(SNAPSHOT)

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
