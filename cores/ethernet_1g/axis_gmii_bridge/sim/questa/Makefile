TEST ?= axis_gmii_smoke_test
TESTS = axis_gmii_smoke_test axis_gmii_size_sweep_test \
        axis_gmii_backpressure_test axis_gmii_flow_ctrl_test \
        axis_gmii_err_inject_test

.PHONY: gui sim regress clean

gui:
	vsim -do "set TEST_NAME $(TEST); do run.do"

sim:
	vsim -c -l $(TEST).log -do "set TEST_NAME $(TEST); do run.do; quit -f"

regress:
	@rm -f *.log
	@for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		vsim -c -l $$t.log -do "set TEST_NAME $$t; do run.do; quit -f" > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $$t.log; \
	done

clean:
	rm -rf work modelsim.ini transcript *.wlf *.log *.jou *.vstf
