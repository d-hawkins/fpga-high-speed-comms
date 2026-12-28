VIVADO ?= vivado

.PHONY: all ip clean

all: ip

ip:
	$(VIVADO) -mode batch -notrace -source gen_ip.tcl -log vivado_ip.log -journal vivado_ip.jou

clean:
	rm -rf build *.log *.jou .Xil dfx_runtime.txt
