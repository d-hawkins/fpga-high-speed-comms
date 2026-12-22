TEST ?= axis_sgmii_smoke_test
ENABLE_AN ?= 1
TESTS = axis_sgmii_smoke_test axis_sgmii_size_sweep_test \
        axis_sgmii_backpressure_test axis_sgmii_flow_ctrl_test \
        axis_sgmii_err_inject_test

.PHONY: ip gui sim regress_an regress_fixed1g regress clean

ip:
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_an/ip/
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/

gui:
	vsim -do "set TEST_NAME $(TEST); set ENABLE_AN $(ENABLE_AN); do run.do"

sim:
	vsim -c -l $(TEST)_an$(ENABLE_AN).log -do "set TEST_NAME $(TEST); set ENABLE_AN $(ENABLE_AN); do run.do; quit -f"

regress_an:
	@rm -f *_an1.log
	@for t in $(TESTS); do \
		echo "=== [ENABLE_AN=1] Running $$t ==="; \
		vsim -c -l $${t}_an1.log -do "set TEST_NAME $$t; set ENABLE_AN 1; do run.do; quit -f" > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $${t}_an1.log; \
	done

regress_fixed1g:
	@rm -f *_an0.log
	@for t in $(TESTS); do \
		echo "=== [ENABLE_AN=0] Running $$t ==="; \
		vsim -c -l $${t}_an0.log -do "set TEST_NAME $$t; set ENABLE_AN 0; do run.do; quit -f" > /dev/null; \
		grep -E "SCB_REPORT|UVM_ERROR|UVM_FATAL" $${t}_an0.log; \
	done

regress: regress_an regress_fixed1g

clean:
	rm -rf work modelsim.ini transcript *.wlf *.log *.jou *.vstf

ip_clean:
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_an/ip/ clean
	$(MAKE) -C ../../../../../boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/ clean
