Vivado 2025.2 XSIM Simulation Guide

This directory contains the build scripts, Tcl helpers, and documentation for compiling and running the MDIO UVM verification environment using AMD Vivado 2025.2 XSIM under Windows (MinGW64).

Prerequisites

• AMD Vivado 2025.2 (includes precompiled UVM 1.2 via -L uvm)
• MinGW64 / MSYS2 with GNU make

Adding Vivado to Your MinGW64 PATH

If XILINX_VIVADO points to your Vivado installation (for example, C:\software\AMD\2025.2\Vivado), export its bin folder in your MinGW64 shell before running make:
bash
export PATH="$(cygpath -u "$XILINX_VIVADO")/bin:$PATH"
Use code with caution.
Verify that xvlog, xelab, and xsim resolve properly:
bash
which xvlog
Use code with caution.

Directory Contents


File	Description
Makefile
	MinGW64 make targets for compiling, elaborating, GUI debugging, and running batch regressions.
run.tcl
	Batch simulation script (run all; quit).
wave.tcl
	Adds rst_n, mdc, mdio, and internal Master/Slave output-enable signals to the XSIM waveform viewer.
../compile.f
	Shared source and include filelist (-i ../../agent, -i ../../tb) used by both XSIM and QuestaSim.


Available Tests

1. mdio_c22_single_test — Single Clause 22 write followed by a single readback (default).
2. mdio_c45_single_test — Single Clause 45 Address + Write followed by Address + Readback.
3. mdio_c22_rand_test — Writes random 16-bit data to 10 random Clause 22 {PHY, REG} locations and verifies all 10 readbacks.
4. mdio_c45_rand_test — Writes random 16-bit data to 10 random Clause 45 {PRT, DEV, ADDR} locations and verifies all 10 readbacks.

Running Simulations (MinGW64)

Run all commands from inside sim/xsim/:
• Interactive GUI Mode (with preloaded waveforms):bash
make gui TEST=mdio_c22_single_test
Use code with caution.
• Single Batch Test:bash
make sim TEST=mdio_c45_rand_test
Use code with caution.
• Full 4-Test Regression:bash
make regress
Use code with caution.
Compiles and elaborates the snapshot once (tb_top_sim), runs all four tests sequentially, saves individual <test_name>.log files, and prints the SCB_REPORT, UVM_ERROR, and UVM_FATAL summary for each test.
• Clean Generated Build Artifacts:bash
make clean
Use code with caution.
Removes xsim.dir/, *.log, *.jou, *.pb, *.wdb, *.f, and .Xil/.

Vivado XSIM Implementation Notes

• Shared Filelist Syntax (-i vs. +incdir+): xvlog does not accept +incdir+ inside -f filelists. ../compile.f uses -i <dir>, which works natively in both xvlog and QuestaSim vlog.
• Windows Plusarg Handling (xsim_args.f): On Windows, xsim.bat passes arguments through cmd.exe, which splits unquoted or shell-stripped = characters inside -testplusarg UVM_TESTNAME=<test>. The Makefile writes -testplusarg UVM_TESTNAME=<test> into a temporary xsim_args.f file and passes -f xsim_args.f directly to xsim so runtime test selection works reliably.
• UVM 1.2 Library: Both xvlog and xelab link against Vivado's built-in UVM 1.2 library via -L uvm.