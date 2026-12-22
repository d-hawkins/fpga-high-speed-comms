TEST ?= pg047_1000m_test
TESTS = pg047_1000m_test pg047_100m_test pg047_10m_test \
        pg047_err_inject_test pg047_frame_stress_test pg047_reconfig_speed_test

.PHONY: ip gui sim regress clean ip_clean

ip:
	vivado -mode batch -source ../../ip/gen_ip.tcl -log vivado_ip.log -journal vivado_ip.jou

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
	rm -rf work questa_lib modelsim.ini transcript *.wlf *.log *.jou .Xil *.vstf dfx_runtime.txt

ip_clean:
	rm -rf ../../ip/build
