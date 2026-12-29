# ----------------------------------------------------------------------------
# scripts/xsim/common.mk
# Shared Vivado XSIM rules included by core/VIP/board sim/xsim/Makefiles.
# Expects REPO to be defined by the including Makefile, and ../tests.lst to
# list the UVM tests (one per line).
# Optional overrides: SIM_TCL, EXTRA_TCL, SNAPSHOT, XVLOG_ARGS, XELAB_ARGS, XSIM_ARGS, LOG_SUFFIX, REGRESS_TARGETS, EXTRA_CLEAN
# ----------------------------------------------------------------------------

TESTS           ?= $(shell awk 'NF && $$1 !~ /^#/ { gsub(/\r/, ""); print $$1 }' ../tests.lst)
TEST            ?= $(firstword $(TESTS))
VERBOSITY       ?= UVM_MEDIUM
SIM_TCL         ?= sim.tcl
EXTRA_TCL       ?=
SNAPSHOT        ?= tb_top_sim
XVLOG_ARGS      ?=
XELAB_ARGS      ?=
XSIM_ARGS       ?=
LOG_SUFFIX      ?=
REGRESS_TARGETS ?= regress_default
DEBUG_LVL       ?= typical
BUILD_STAMP     := .build_$(SNAPSHOT).done
EXTRA_CLEAN     ?=

.PHONY: build gui sim regress regress_default clean

$(BUILD_STAMP):
	@t0=$$(date +%s); \
	printf '%s\n' \
		'set BUILD_ONLY 1' \
		'set SNAPSHOT "$(SNAPSHOT)"' \
		'set DEBUG_LVL "$(DEBUG_LVL)"' \
		'set XVLOG_ARGS {$(XVLOG_ARGS)}' \
		'set XELAB_ARGS {$(XELAB_ARGS)}' \
		'$(EXTRA_TCL)' \
		'if {[catch {source $(SIM_TCL)} err]} { puts stderr $$::errorInfo; exit 1 }' | tclsh && \
	touch $(BUILD_STAMP) && \
	t1=$$(date +%s) && \
	echo "=== XSIM build/elaboration ($(SNAPSHOT)) time: $$((t1 - t0))s ==="

build: $(BUILD_STAMP)

gui:
	$(MAKE) $(BUILD_STAMP) DEBUG_LVL=all
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	@printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f
	@printf -- "-testplusarg GUI_MODE=1\n" >> xsim_args.f
	xsim $(SNAPSHOT) -gui -onfinish stop $(XSIM_ARGS) -f xsim_args.f -tclbatch $(SIM_TCL)

sim: $(BUILD_STAMP)
	@printf -- "-testplusarg UVM_TESTNAME=$(TEST)\n" > xsim_args.f
	@printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f
	xsim $(SNAPSHOT) -onfinish quit $(XSIM_ARGS) -f xsim_args.f -log $(TEST)$(LOG_SUFFIX).log -tclbatch $(SIM_TCL)

regress:
	@t_start=$$(date +%s); \
	$(MAKE) $(REGRESS_TARGETS); \
	rc=$$?; \
	t_end=$$(date +%s); \
	echo "=== Total XSIM regression time: $$((t_end - t_start))s ==="; \
	exit $$rc

regress_default: $(BUILD_STAMP)
	@for t in $(TESTS); do rm -f $${t}$(LOG_SUFFIX).log $${t}.log; done
	@status=0; \
	for t in $(TESTS); do \
		t0=$$(date +%s); \
		echo "=== Running $${t}$(LOG_SUFFIX) ==="; \
		printf -- "-testplusarg UVM_TESTNAME=$${t}\n" > xsim_args.f; \
		printf -- "-testplusarg UVM_VERBOSITY=$(VERBOSITY)\n" >> xsim_args.f; \
		xsim $(SNAPSHOT) -onfinish quit $(XSIM_ARGS) -f xsim_args.f -log $${t}$(LOG_SUFFIX).log -tclbatch $(SIM_TCL) > /dev/null; \
		t1=$$(date +%s); \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $${t}$(LOG_SUFFIX).log; \
		echo "Elapsed: $$((t1 - t0))s"; \
		if ! grep -q "UVM_ERROR :    0" $${t}$(LOG_SUFFIX).log || ! grep -q "UVM_FATAL :    0" $${t}$(LOG_SUFFIX).log; then \
			echo "FAIL: $${t}$(LOG_SUFFIX)"; \
			status=1; \
		fi; \
	done; \
	exit $$status

clean:
	rm -rf xsim.dir *.jou *.log *.pb *.wdb *.f .Xil .build_*.done dfx_runtime.txt $(EXTRA_CLEAN)
