# ----------------------------------------------------------------------------
# scripts/questa/common.mk
# Shared QuestaSim rules included by core/VIP/board sim/questa/Makefiles.
# Expects REPO to be defined by the including Makefile, and ../tests.lst to
# list the UVM tests (one per line).
# Optional overrides: SIM_TCL, EXTRA_TCL, VLOG_ARGS, VSIM_EXTRA_ARGS, GLBL_TOP, LOG_SUFFIX, REGRESS_TARGETS, EXTRA_CLEAN
# ----------------------------------------------------------------------------

TESTS           ?= $(shell awk 'NF && $$1 !~ /^#/ { gsub(/\r/, ""); print $$1 }' ../tests.lst)
TEST            ?= $(firstword $(TESTS))
VERBOSITY       ?= UVM_MEDIUM
SIM_TCL         ?= sim.tcl
EXTRA_TCL       ?=
VLOG_ARGS       ?=
VSIM_EXTRA_ARGS ?=
GLBL_TOP        ?= work.glbl
LOG_SUFFIX      ?=
REGRESS_TARGETS ?= regress_default
EXTRA_CLEAN     ?=
BUILD_STAMP     := .build_questa.done
LIC_RETRIES     ?= 3
LIC_DELAY       ?= 5

define RUN_VSIM_WITH_RETRY
	attempt=1; \
	while [ $$attempt -le $(LIC_RETRIES) ]; do \
		vsim -c -l $(1) -do "$(2); quit -f" > /dev/null; \
		if grep -Eq "vsim-7099|Failure to checkout" $(1); then \
			echo "License checkout failed (attempt $$attempt/$(LIC_RETRIES)), retrying in $(LIC_DELAY)s..."; \
			sleep $(LIC_DELAY); \
			attempt=$$((attempt + 1)); \
		else \
			break; \
		fi; \
	done
endef

.PHONY: build gui sim regress regress_default clean

$(BUILD_STAMP):
	@t0=$$(date +%s); \
	$(call RUN_VSIM_WITH_RETRY,compile_questa.log,set COMPILE_ONLY 1; set GLBL_TOP "$(GLBL_TOP)"; set VLOG_ARGS {$(VLOG_ARGS)}; $(EXTRA_TCL) source $(SIM_TCL)) && \
	touch $(BUILD_STAMP) && \
	t1=$$(date +%s) && \
	echo "=== QuestaSim build/compile time: $$((t1 - t0))s ==="

build: $(BUILD_STAMP)

gui: $(BUILD_STAMP)
	vsim -do "set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); set GLBL_TOP \"$(GLBL_TOP)\"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(SIM_TCL)"

sim: $(BUILD_STAMP)
	@$(call RUN_VSIM_WITH_RETRY,$(TEST)$(LOG_SUFFIX).log,set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); set GLBL_TOP "$(GLBL_TOP)"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(SIM_TCL))

regress:
	@t_start=$$(date +%s); \
	$(MAKE) $(REGRESS_TARGETS); \
	rc=$$?; \
	t_end=$$(date +%s); \
	echo "=== Total QuestaSim regression time: $$((t_end - t_start))s ==="; \
	exit $$rc

regress_default: $(BUILD_STAMP)
	@for t in $(TESTS); do rm -f $${t}$(LOG_SUFFIX).log $${t}.log; done
	@status=0; \
	for t in $(TESTS); do \
		t0=$$(date +%s); \
		echo "=== Running $${t}$(LOG_SUFFIX) ==="; \
		$(call RUN_VSIM_WITH_RETRY,$${t}$(LOG_SUFFIX).log,set TEST_NAME $${t}; set VERBOSITY $(VERBOSITY); set GLBL_TOP "$(GLBL_TOP)"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(SIM_TCL)); \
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
	rm -rf work questa_lib modelsim.ini transcript *.wlf *.log *.jou *.vstf .build_questa.done $(EXTRA_CLEAN)
