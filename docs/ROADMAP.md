# FPGA High-Speed Communications - Project Roadmap & Status

Last Updated: 2026-12-22

This document tracks completed verification milestones and planned development phases across `vips/`, `cores/`, `boards/`, `software/`, and `docs/`.

---

## Completed Milestones

### Phase 1: Vendor-Agnostic UVM 1.2 Verification IPs (`vips/`)
- [x] `vips/axil_vip` - AMBA AXI4-Lite Master, Slave, and Monitor (QuestaSim & Vivado XSIM verified)
- [x] `vips/axis_vip` - AMBA AXI4-Stream Master, Slave, and Monitor with back-to-back streaming & `TREADY` stalls
- [x] `vips/mdio_vip` - IEEE 802.3 Clause 22 & Clause 45 serial management Master and Monitor
- [x] `vips/gmii_vip` - 10/100/1000 Mbps GMII Master and Monitor with `clk_en` gating & error injection
- [x] `vips/sgmii_vip` - 1.25 Gbps DDR 8B/10B serial SGMII link partner & Clause 37 Auto-Negotiation BFM

### Phase 2: KCU105 PG047 LVDS SGMII Bring-Up (`boards/xilinx/kcu105/`)
- [x] `pg047_sgmii_an` - Xilinx PG047 SGMII IP (`10/100/1000 Mbps`, MDIO + Clause 37 AN) + UVM regressions
- [x] `pg047_sgmii_fixed1g` - Xilinx PG047 SGMII IP (Fixed `1000 Mbps`, no MDIO/AN) + UVM regressions

### Phase 3: 1G Ethernet AXI4-Stream Bridges (`cores/ethernet_1g/`)
- [x] `axis_gmii_bridge` - Vendor-agnostic AXI4-Stream <-> GMII tunnel bridge (`0x88B5` framing, automatic fragmentation/reassembly, XON/XOFF flow control + watchdog, AXI4-Lite DFT counters) - 5/5 tests passing on QuestaSim & XSIM
- [x] `axis_sgmii_bridge` - Parameterized (`ENABLE_AN = 1` vs `0`) AXI4-Stream <-> LVDS SGMII bridge - 10/10 regressions passing on QuestaSim & XSIM

### Phase 4: Initial Technical Reference & Datasheet (`docs/`)
- [x] LaTeX book framework (`docs/fpga-high-speed-comms.tex`) + Chapters 1-5 + WaveDrom JSON timing sources

---

## Upcoming Development Phases

### Phase 5: KCU105 Hardware Build & Board Pinouts (`boards/xilinx/kcu105/`)
- [ ] `boards/xilinx/kcu105/common/` - Unmanaged Tcl pinout & clock constraint scripts (`read_xdc -unmanaged`) for KCU105 RJ45 SGMII, SFP+, clocks, LEDs, and UART
- [ ] `boards/xilinx/kcu105/kcu105_sgmii_demo/` - Synthesizable KCU105 top-level wrapper (loopback / packet generator + Vivado bitstream build Tcl)

### Phase 6: Host PC Software (`software/`)
- [ ] `software/python/` - Raw Ethernet / Scapy test utilities for `0x88B5` tunnel frame TX/RX and DFT counter polling
- [ ] `software/cpp/` - High-throughput C++ host applications (Npcap/raw Ethernet and FTDI D3XX DLL interface)

### Phase 7: USB 3.0
- [ ] `usb3_ft60x_vip` & `ft60x_sync_fifo_bridge` - FTDI FT600/FT601 32-bit synchronous FIFO interface
- [ ] Cypress EZ-USB FX3 / FX10 GPIF II bridge

### Phase 8: Microchip Board Ports (`boards/microchip`)
- [ ] Microchip SmartFusion2 Advanced Development Kit (`boards/microchip/sf2_adv/`)
- [ ] Microchip PolarFire Evaluation Board (`boards/microchip/pf_eval/`)
- [ ] Microchip PolarFire SoC Video Kit (`boards/microchip/pfsoc_video/`)

### Phase 9: Lattice CertusPro-NX (`boards/lattice`)
- [ ] Lattice CertusPro-NX port (`boards/lattice/certuspro_nx/`)

### Phase 10: High-Speed Transceivers
- [ ] High-speed serial transceiver framing cores (Aurora 8B/10B / 64B/66B and LiteFast link layer)

### Phase 11: 10G Ethernet
- [ ] `xgmii_vip` - 64-bit XGMII (`156.25 MHz`) UVM Verification IP
- [ ] `axis_xgmii_bridge` - 64-bit AXI4-Stream <-> XGMII bridge + 10GBASE-R PCS/PMA integration on KCU105 SFP+

### Phase 12: PCIe
- [ ] Xilinx PCIe Gen2/Gen3 AXI4-Stream DMA bridge
- [ ] Microchip PolarFire / PolarFire SoC DMA bridge

### Phase 13: Documentation Diagrams & Expansion (`docs/`)
- [ ] Draw.io & Inkscape vector block diagrams exported to `docs/figures/`
- [ ] Chapters covering KCU105 hardware bring-up, host software, 10G Ethernet, USB 3.0, PCIe, and transceivers
