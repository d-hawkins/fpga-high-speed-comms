# ----------------------------------------------------------------------------
# scripts/xsim/common.mk
# Shared Vivado XSIM rules included by core/VIP sim/xsim/Makefiles.
# Expects REPO, TEST, and TESTS to be defined by the including Makefile.
# ----------------------------------------------------------------------------

VERBOSITY ?= UVM_MEDIUM
SNAPSHOT  ?= tb_top_sim
RUN_TCL   ?= $(REPO)/scripts/xsim/run_common.tcl

.PHONY: build gui sim regress clean

build:
	xvlog -sv -L uvm -L xpm \
		"$(XILINX_VIVADO)/data/verilog/src/glbl.v" \
		-f ../compile.f
	xelab -L uvm -L xpm -L unisims_ver -L unimacro_ver -L secureip \
		-timescale 1ns/1ps -debug all tb_top glbl -s $(SNAPSHOT)

gui: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	@printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f
	@printf -- "-testplusarg GUI_MODE=1\n" >> xsim_args.f
	xsim $(SNAPSHOT) -gui -onfinish stop -f xsim_args.f -tclbatch $(RUN_TCL)

sim: build
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	@printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f
	xsim $(SNAPSHOT) -onfinish quit -f xsim_args.f -log $(TEST).log -tclbatch $(RUN_TCL)

regress: build
	@rm -f *.log
	@status=0; \
	for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		printf -- "-testplusarg UVM_TESTNAME=$$t\n" > xsim_args.f; \
		printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f; \
		xsim $(SNAPSHOT) -onfinish quit -f xsim_args.f -log $$t.log -tclbatch $(RUN_TCL) > /dev/null; \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $$t.log; \
		if ! grep -q "UVM_ERROR :    0" $$t.log || ! grep -q "UVM_FATAL :    0" $$t.log; then \
			echo "FAIL: $$t"; \
			status=1; \
		fi; \
	done; \
	exit $$status

clean:
	rm -rf xsim.dir *.jou *.log *.pb *.wdb *.f .Xil dfx_runtime.txt
