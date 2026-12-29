# FPGA High-Speed Communications

12/29/2026 D. W. Hawkins (dwh@caltech.edu)

## Introduction

This open-source repository provides reusable RTL IP cores, SystemVerilog UVM 1.2 Verification IPs (VIPs), board-level bring-up projects, host software, and technical documentation for Field Programmable Gate Array (FPGA) High-Speed Communications, e.g., 1G/10G Ethernet, USB 3.0, PCIe, and high-speed serial transceivers.

## Repository Architecture

- `scripts/` - Shared simulator build, compilation, and execution scripts (`scripts/questa/` and `scripts/xsim/`) used across all VIPs, cores, and board testbenches.
- `vips/` - Vendor-agnostic UVM 1.2 Verification IPs (`axi4_vip`, `axil_vip`, `axis_vip`, `mdio_vip`, `gmii_vip`, and 1.25 Gbps 8B/10B `sgmii_vip`) with standalone self-tests.
- `cores/` - Reusable RTL IP cores and full UVM verification environments:
  - `cores/ethernet_1g/axil_mdio_master/` - AXI4-Lite to IEEE 802.3 Clause 22 / Clause 45 MDIO management controller with PHY interrupt synchronization and timeout handling.
  - `cores/ethernet_1g/axis_gmii_bridge/` - AXI4-Stream <-> GMII tunnel bridge with automatic fragmentation/reassembly, XON/XOFF flow control, and AXI4-Lite DFT counters.
  - `cores/ethernet_1g/axis_sgmii_bridge/` - Parameterized (`ENABLE_AN = 1` vs `0`, `VENDOR = xilinx` / `microchip`) AXI4-Stream <-> LVDS SGMII bridge.
  - `cores/ethernet_1g/axis_tunnel_framer/` - Bus-agnostic 16-byte tunnel framer/parser (`WRITE_REQ`, `READ_REQ`, `STATUS_REQ`) for streaming host commands over AXI4-Stream.
  - `cores/ethernet_1g/axis_axi4_bridge/` - Parameterized AXI4-Stream tunnel to AXI4 Full / AXI4-Lite bridge with pipelined multi-tag burst transactions and address window protection.
- `boards/` - Vendor- and board-specific IP scripts, unmanaged pin constraints, and hardware projects:
  - `boards/xilinx/kcu105/pg047_sgmii_an/` & `pg047_sgmii_fixed1g/` - PG047 1G SGMII PCS/PMA IP verification wrappers (`ENABLE_AN = 1` and `0`).
  - `boards/xilinx/kcu105/pg047_sgmii_demo/` - Full-chip KCU105 1G SGMII Ethernet hardware loopback & throughput benchmark (`EtherType 0x88B5`).
  - `boards/xilinx/kcu105/pg047_sgmii_ddr4/` - Full-chip KCU105 1G SGMII Ethernet to 2 GB DDR4-2400 SODIMM bridge (`720 Mbps` write / `762 Mbps` read verified on hardware).
- `docs/` - LaTeX technical manual (`docs/fpga-high-speed-comms.pdf`) and editable WaveDrom/Draw.io diagram sources.

## Quick Start

1. Generate the KCU105 PG047 SGMII IP cores (also triggered automatically by `make regress`):  
   ~~~
   make ip
   ~~~
2. Run all UVM regressions across QuestaSim and Vivado XSIM (or run each simulator individually):  
   ~~~
   make regress
   make regress_questa
   make regress_xsim
   ~~~
3. Build the host C++ Npcap Ethernet utilities (`sw/`):  
   ~~~
   make sw
   ~~~
4. Build the LaTeX reference manual (requires MiKTeX or TeX Live):  
   ~~~
   make -C docs && make -C docs clean
   ~~~
5. Clean all simulator temporary files (or use `distclean` to also remove generated Vivado IP builds and host executables):  
   ~~~
   make clean
   make distclean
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
