REPO := $(shell git rev-parse --show-toplevel)

.DEFAULT_GOAL := bit
.PHONY: bit export_sim clean check_vivado_closed

bit: check_vivado_closed
	@mkdir -p build
	vivado -mode batch -notrace -source build.tcl -log build/vivado_batch.log -journal build/vivado_batch.jou

export_sim: check_vivado_closed
	@mkdir -p build
	SKIP_SYNTH=1 vivado -mode batch -notrace -source build.tcl -log build/vivado_export_sim.log -journal build/vivado_export_sim.jou

clean: check_vivado_closed
	rm -rf build .Xil *.log *.jou *.str dfx_runtime.txt

check_vivado_closed:
	@if command -v tasklist.exe >/dev/null 2>&1; then \
		if tasklist.exe 2>/dev/null | grep -qi "vivado.exe"; then \
			echo "Error: vivado.exe is currently running. Please close Vivado before running make."; \
			exit 1; \
		fi; \
	elif pgrep -x vivado >/dev/null 2>&1; then \
		echo "Error: vivado is currently running. Please close Vivado before running make."; \
		exit 1; \
	fi
	@if [ -d build ] && ! mv build build_chk 2>/dev/null; then \
		echo "Error: build/ is locked by an open process. Please close Vivado before running make."; \
		exit 1; \
	elif [ -d build_chk ]; then \
		mv build_chk build; \
	fi
