TEST ?= axis_gmii_smoke_test
SNAPSHOT ?= tb_top_sim
TESTS = axis_gmii_smoke_test axis_gmii_size_sweep_test \
        axis_gmii_backpressure_test axis_gmii_flow_ctrl_test \
        axis_gmii_err_inject_test

.PHONY: build gui sim regress clean

build:
	xvlog -sv -L uvm -L xpm \
		-i ../../../../../vips/axil_vip/agent \
		-i ../../../../../vips/axis_vip/agent \
		-i ../../../../../vips/gmii_vip/agent \
		-i ../../tb \
		"$(XILINX_VIVADO)/data/verilog/src/glbl.v" \
		-f ../compile.f
	xelab -L uvm -L xpm -L unisims_ver -L unimacro_ver -L secureip \
		-timescale 1ns/1ps -debug typical tb_top glbl -s $(SNAPSHOT)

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
