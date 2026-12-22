TEST ?= axil_single_rw_test
TESTS = axil_single_rw_test axil_wstrb_test axil_rand_rw_test

.PHONY: gui sim regress clean

gui:
	vsim -do "do run.do $(TEST)"

sim:
	vsim -c -l $(TEST).log -do "do run.do $(TEST); quit -f"

regress:
	@rm -f *.log
	@for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		vsim -c -l $$t.log -do "do run.do $$t; quit -f" > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $$t.log; \
	done

clean:
	rm -rf work modelsim.ini transcript *.wlf *.log *.vstf
