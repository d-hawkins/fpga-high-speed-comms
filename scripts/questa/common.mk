# ----------------------------------------------------------------------------
# scripts/questa/common.mk
# Shared QuestaSim rules included by core/VIP sim/questa/Makefiles.
# Expects REPO, TEST, and TESTS to be defined by the including Makefile.
# Optional overrides: EXTRA_TCL, VLOG_ARGS, VSIM_EXTRA_ARGS, GLBL_TOP, LOG_SUFFIX, REGRESS_TARGETS, EXTRA_CLEAN
# ----------------------------------------------------------------------------

VERBOSITY       ?= UVM_MEDIUM
RUN_TCL         ?= $(REPO)/scripts/questa/run_common.tcl
EXTRA_TCL       ?=
VLOG_ARGS       ?=
VSIM_EXTRA_ARGS ?=
GLBL_TOP        ?= work.glbl
LOG_SUFFIX      ?=
REGRESS_TARGETS ?= regress_default
EXTRA_CLEAN     ?=
BUILD_STAMP     := .build_questa.done

.PHONY: build gui sim regress regress_default clean

$(BUILD_STAMP):
	@t0=$$(date +%s); \
	vsim -licqueue -c -l compile_questa.log -do "set COMPILE_ONLY 1; set GLBL_TOP \"$(GLBL_TOP)\"; set VLOG_ARGS {$(VLOG_ARGS)}; $(EXTRA_TCL) source $(RUN_TCL); quit -f" && \
	touch $(BUILD_STAMP) && \
	t1=$$(date +%s) && \
	echo "=== QuestaSim build/compile time: $$((t1 - t0))s ==="

build: $(BUILD_STAMP)

gui: $(BUILD_STAMP)
	vsim -licqueue -do "set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); set GLBL_TOP \"$(GLBL_TOP)\"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(RUN_TCL)"

sim: $(BUILD_STAMP)
	vsim -licqueue -c -l $(TEST)$(LOG_SUFFIX).log -do "set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); set GLBL_TOP \"$(GLBL_TOP)\"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(RUN_TCL); quit -f"

regress:
	@t_start=$$(date +%s); \
	$(MAKE) $(REGRESS_TARGETS); \
	rc=$$?; \
	t_end=$$(date +%s); \
	echo "=== Total QuestaSim regression time: $$((t_end - t_start))s ==="; \
	exit $$rc

regress_default: $(BUILD_STAMP)
	@rm -f *.log
	@status=0; \
	for t in $(TESTS); do \
		t0=$$(date +%s); \
		echo "=== Running $$t ==="; \
		vsim -licqueue -c -l $$t.log -do "set TEST_NAME $$t; set VERBOSITY $(VERBOSITY); set GLBL_TOP \"$(GLBL_TOP)\"; set VSIM_EXTRA_ARGS {$(VSIM_EXTRA_ARGS)}; $(EXTRA_TCL) source $(RUN_TCL); quit -f" > /dev/null; \
		t1=$$(date +%s); \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $$t.log; \
		echo "Elapsed: $$((t1 - t0))s"; \
		if ! grep -q "UVM_ERROR :    0" $$t.log || ! grep -q "UVM_FATAL :    0" $$t.log; then \
			echo "FAIL: $$t"; \
			status=1; \
		fi; \
	done; \
	exit $$status

clean:
	rm -rf work modelsim.ini transcript *.wlf *.log *.jou *.vstf .build_questa.done $(EXTRA_CLEAN)
