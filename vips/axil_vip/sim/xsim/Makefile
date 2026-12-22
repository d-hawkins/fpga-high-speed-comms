TEST ?= axil_single_rw_test
SNAPSHOT ?= tb_top_sim
TESTS = axil_single_rw_test axil_wstrb_test axil_rand_rw_test

.PHONY: build sim regress clean

build:
	xvlog -sv -L uvm \
		-i ../../agent \
		-i ../../tb \
		-f ../compile.f
	xelab -L uvm -timescale 1ns/1ps -debug typical tb_top -s $(SNAPSHOT)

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
