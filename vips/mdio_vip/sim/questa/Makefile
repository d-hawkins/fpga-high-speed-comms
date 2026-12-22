TEST ?= mdio_c22_single_test
TESTS = mdio_c22_single_test mdio_c45_single_test mdio_c22_rand_test mdio_c45_rand_test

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
	rm -rf work modelsim.ini transcript *.wlf *.log *.vstf
