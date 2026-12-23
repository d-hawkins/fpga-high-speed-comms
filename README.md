# FPGA High-Speed Communications

12/22/2026 D. W. Hawkins (dwh@caltech.edu)

## Introduction

This repository contains IP cores for Field Programmable Gate Array (FPGA) High-Speed Communications, eg., Ethernet, USB3, PCIe, and transceivers.

This open-source repository provides reusable RTL IP cores, SystemVerilog UVM Verification IPs (VIPs), board-level bring-up projects, host software, and technical documentation for Field Programmable Gate Array (FPGA) High-Speed Communications, eg., 1G/10G Ethernet, USB 3.0, PCIe, and high-speed serial transceivers.

## Repository Architecture

- `vips/` - Vendor-agnostic UVM 1.2 Verification IPs (`axil_vip`, `axis_vip`, `mdio_vip`, `gmii_vip`, and 1.25 Gbps 8B/10B `sgmii_vip`) with standalone unit tests.
- `cores/` - Reusable RTL IP cores and full UVM verification environments:
  - `cores/ethernet_1g/axis_gmii_bridge/` - AXI4-Stream <-> GMII tunnel bridge with automatic fragmentation/reassembly, XON/XOFF flow control, and AXI4-Lite DFT counters.
  - `cores/ethernet_1g/axis_sgmii_bridge/` - Parameterized (`ENABLE_AN = 1` vs `0`) AXI4-Stream <-> LVDS SGMII bridge.
- `boards/` - Vendor- and board-specific IP scripts, unmanaged pin constraints, and hardware projects (starting with `boards/xilinx/kcu105/`).
- `docs/` - LaTeX technical manual (`docs/fpga-high-speed-comms.pdf`) and editable WaveDrom/Draw.io diagram sources.

## Quick Start

1. Generate the KCU105 PG047 SGMII IP cores:  
   ~~~
   make ip
   ~~~
2. Run all UVM regressions across QuestaSim and Vivado XSIM:  
   ~~~
   make regress
   ~~~
3. Build the LaTeX reference manual (requires MiKTeX or TeX Live):  
   ~~~
   make -C docs && make -C docs clean
   ~~~
4. Clean all simulator temporary files:  
   ~~~
   make clean
   ~~~

## Git LFS Installation

This repository was created using the github web interface, then checked out using Windows 11 MinGW64 bash, and git LFS was installed using  

~~~
$ git clone git@github.com:d-hawkins/fpga-high-speed-comms.git
$ cd fpga-high-speed-comms/
$ git lfs install
$ git lfs pull
~~~

The .gitattributes file from another repo was then copied to this repo, and that file checked in.  

~~~
$ git add .gitattributes
$ git commit -m "Git LFS tracking" .gitattributes
$ git push
~~~

The .gitattributes file contains file extension patterns for the majority of binary file types that could be checked into the repo (additional patterns can be added as needed).

