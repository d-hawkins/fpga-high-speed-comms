# FPGA High-Speed Communications - Project Roadmap & Status

Last Updated: 2026-12-29

This document tracks completed verification milestones and planned development phases across `vips/`, `cores/`, `boards/`, `scripts/`, `sw/`, and `docs/`.

---

## Completed Milestones

### Phase 1: Vendor-Agnostic UVM 1.2 Verification IPs (`vips/`)
- [x] `vips/axi4_vip` - AMBA AXI4 Verification IP (QuestaSim & Vivado XSIM verified)
- [x] `vips/axil_vip` - AMBA AXI4-Lite Master, Slave, and Monitor (QuestaSim & Vivado XSIM verified)
- [x] `vips/axis_vip` - AMBA AXI4-Stream Master, Slave, and Monitor with back-to-back streaming & `TREADY` stalls
- [x] `vips/mdio_vip` - IEEE 802.3 Clause 22 & Clause 45 serial management Master and Monitor
- [x] `vips/gmii_vip` - 10/100/1000 Mbps GMII Master and Monitor with `clk_en` gating & error injection
- [x] `vips/sgmii_vip` - 1.25 Gbps DDR 8B/10B serial SGMII link partner & Clause 37 Auto-Negotiation BFM

### Phase 2: KCU105 PG047 LVDS SGMII & DDR4 Hardware Bring-Up (`boards/xilinx/kcu105/`)
- [x] `pg047_sgmii_an` - Xilinx PG047 SGMII IP (`10/100/1000 Mbps`, MDIO + Clause 37 AN) + UVM regressions
- [x] `pg047_sgmii_fixed1g` - Xilinx PG047 SGMII IP (Fixed `1000 Mbps`, no MDIO/AN) + UVM regressions
- [x] `pg047_sgmii_demo` - KCU105 SGMII demo target
- [x] `pg047_sgmii_ddr4` - KCU105 SGMII + 2 GB DDR4-2400 SODIMM verified end-to-end on hardware (720.06 Mbps write / 762.29 Mbps read via `kcu105_ddr4_app.exe --window 64` and `kcu105_ddr4_gen.py`)

### Phase 3: 1G Ethernet AXI4-Stream Bridges & Framing (`cores/ethernet_1g/`)
- [x] `axil_mdio_master` - AXI4-Lite MDIO master core
- [x] `axis_gmii_bridge` - Vendor-agnostic AXI4-Stream <-> GMII tunnel bridge (`0x88B5` framing, automatic fragmentation/reassembly, XON/XOFF flow control + watchdog, AXI4-Lite DFT counters) - 5/5 tests passing on QuestaSim & XSIM
- [x] `axis_sgmii_bridge` - Parameterized (`ENABLE_AN = 1` vs `0`) AXI4-Stream <-> LVDS SGMII bridge - 10/10 regressions passing on QuestaSim & XSIM
- [x] `axis_tunnel_framer` - Reusable tunnel framing core
- [x] `axis_axi4_bridge` - AXI4-Stream <-> AXI4 bridge

### Phase 4: Initial Technical Reference & Datasheet (`docs/`)
- [x] LaTeX book framework (`docs/fpga-high-speed-comms.tex`) + Chapters 1-5 + WaveDrom JSON timing sources

### Phase 5: Design & Build Automation (`Makefile`, `scripts/`)
- [x] Top-level `Makefile` (`ip`, `regress`, `regress_questa`, `regress_xsim`, `sw`, `clean`, `distclean`) and updated `README.md` files
- [x] `scripts/questa/` and `scripts/vivado/` automation scripts (simulation, IP generation, constraints, and bitstream builds)

### Phase 6: Host PC Software (`sw/`)
- [x] `sw/` utilities integrated across project directories (including `kcu105_ddr4_app.exe` with Npcap/MinGW64 and `kcu105_ddr4_gen.py`)
- [ ] *Future refactoring:* Consolidate common host libraries and standardize Python/C++ tooling layout

---

## Upcoming Development Phases

### Phase 7: USB 3.0 FT601 Transport & KCU105 Parity (Priority 1)
- [ ] `vips/usb3_ft60x_vip` - FTDI FT600/FT601 32-bit synchronous FIFO UVM Verification IP (QuestaSim & XSIM)
- [ ] `ft60x_sync_fifo_bridge` - 32-bit synchronous FIFO <-> AXI4-Stream bridge reusing `axis_tunnel_framer`
- [ ] KCU105 FT601 + DDR4 parity target (USB equivalent of `pg047_sgmii_ddr4` to validate transport independence of the tunnel design)
- [ ] Host D3XX C++/Python verification harness matching the `pg047_sgmii_ddr4` test model
- [ ] *Future expansion:* Cypress EZ-USB FX3 / FX10 GPIF II bridge

### Phase 8: Microchip Board Ports - Ethernet & FMC FT601 USB (Priority 2)
- [ ] Microchip SmartFusion2 Advanced Development Kit (`boards/microchip/sf2_adv/`) - Ethernet & FMC FT601 USB
- [ ] Microchip PolarFire Evaluation Board (`boards/microchip/pf_eval/`) - Ethernet & FMC FT601 USB
- [ ] Microchip PolarFire SoC Video Kit (`boards/microchip/pfsoc_video/`) - Ethernet & FMC FT601 USB

### Phase 9: Additional Bus Bridges (`cores/`)
- [ ] `ahb_lite_tunnel_bridge` - AHB-Lite bridge interface reusing `axis_tunnel_framer` (UVM verification in QuestaSim & XSIM)

### Phase 10: Lattice CertusPro-NX (`boards/lattice/`)
- [ ] Lattice CertusPro-NX port (`boards/lattice/certuspro_nx/`)

### Phase 11: High-Speed Transceivers
- [ ] High-speed serial transceiver framing cores (Aurora 8B/10B / 64B/66B and LiteFast link layer)

### Phase 12: 10G Ethernet
- [ ] `xgmii_vip` - 64-bit XGMII (`156.25 MHz`) UVM Verification IP
- [ ] `axis_xgmii_bridge` - 64-bit AXI4-Stream <-> XGMII bridge + 10GBASE-R PCS/PMA integration on KCU105 SFP+

### Phase 13: PCIe
- [ ] Xilinx PCIe Gen2/Gen3 AXI4-Stream DMA bridge
- [ ] Microchip PolarFire / PolarFire SoC DMA bridge

### Phase 14: Documentation Diagrams & Expansion (`docs/`)
- [ ] Draw.io & Inkscape vector block diagrams exported to `docs/figures/`
- [ ] Chapters covering KCU105 hardware bring-up, DDR4 verification, host software, FT601 USB 3.0, Microchip ports, 10G Ethernet, PCIe, and transceivers