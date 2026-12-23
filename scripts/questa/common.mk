# ----------------------------------------------------------------------------
# scripts/questa/common.mk
# Shared QuestaSim rules included by core/VIP sim/questa/Makefiles.
# Expects REPO, TEST, and TESTS to be defined by the including Makefile.
# ----------------------------------------------------------------------------

VERBOSITY ?= UVM_MEDIUM
RUN_TCL   ?= $(REPO)/scripts/questa/run_common.tcl

.PHONY: gui sim regress clean

gui:
	vsim -do "set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); source $(RUN_TCL)"

sim:
	vsim -c -l $(TEST).log -do "set TEST_NAME $(TEST); set VERBOSITY $(VERBOSITY); source $(RUN_TCL); quit -f"

regress:
	@rm -f *.log
	@status=0; \
	for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		vsim -c -l $$t.log -do "set TEST_NAME $$t; set VERBOSITY $(VERBOSITY); source $(RUN_TCL); quit -f" > /dev/null; \
		grep -E "SCB_SUMMARY|SCB_REPORT|UVM_ERROR :|UVM_FATAL :" $$t.log; \
		if ! grep -q "UVM_ERROR :    0" $$t.log || ! grep -q "UVM_FATAL :    0" $$t.log; then \
			echo "FAIL: $$t"; \
			status=1; \
		fi; \
	done; \
	exit $$status

clean:
	rm -rf work modelsim.ini transcript *.wlf *.log *.jou *.vstf
