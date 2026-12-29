# KCU105 PG047 SGMII + 2 GB DDR4 Tunnel Design

Full-chip reference design for the **Xilinx Kintex UltraScale KCU105** evaluation board bridging a **1G SGMII Ethernet** link (Marvell 88E1111 PHY + AMD/Xilinx PG047 1G/2.5G Ethernet PCS/PMA) to the **2 GB DDR4 SODIMM** (`0x0000_0000`–`0x7FFF_FFFF`) using a lightweight Layer-2 Ethernet tunnel (`EtherType 0x88B5`) and a bus-agnostic AXI4-Stream-to-AXI4 Full bridge (`axis_axi4_bridge`).

---

## 1. System Architecture

```text
Host PC (Npcap C++ / Python)
   │  Layer-2 Ethernet (EtherType 0x88B5, 18B Eth Tunnel + 16B Bus Tunnel, <=1472B payload)
   ▼
Marvell 88E1111 PHY (RJ45 Copper <-> SGMII)
   │
   ▼
axis_sgmii_bridge (PG047 PCS/PMA + GMII-to-AXIS + 32 KB Async FIFOs + XOFF/XON Flow Control)
   │  8-bit AXI4-Stream (125 MHz eth_clk)
   ▼
axis_axi4_bridge (Tunnel Framer/Parser -> 64-bit AXI4 Full Master @ 125 MHz)
   │
   ▼
axi_smartconnect (125 MHz -> 300 MHz CDC, 64-bit -> 512-bit Width Conversion)
   │
   ▼
Xilinx DDR4 MIG (u8_ddr4) ──► KCU105 2 GB DDR4-2400 SODIMM (64-bit DQ)
```

### Control & Memory Address Map

| Domain | Instance | Base Address | Size | Description |
| :--- | :--- | :--- | :--- | :--- |
| **AXI4-Lite Control** (`u1_jtag` JTAG-to-AXI) | `u4_gpio` | `0x0000_0000` | 64 KB | Ch1: LEDs & `control[15:0]` loopback; Ch2: `status` (`[28:24]` PB, `[23:20]` SW, `ddr4_calib_complete`, `eth_reset_n`, `[15:0]` loopback) |
| **AXI4-Lite Control** (`u1_jtag`) | `u5` (`axil_mdio_master`) | `0x0000_2000` | 64 KB | Clause-22 MDIO controller for Marvell 88E1111 (`PHY=7`) & PG047 PCS/PMA (`PHY=1`) |
| **AXI4-Lite Control** (`u1_jtag`) | `u7` (`axis_sgmii_bridge`) | `0x0000_3000` | 64 KB | SGMII bridge control, `ENABLE_AN` strap (`0x303C[31]`), `status_vector`, packet/drop counters |
| **AXI4 Full Data** (`u8` `axis_axi4_bridge`) | `u8_ddr4` (DDR4 MIG) | `0x0000_0000` | 2 GB (`0x8000_0000`) | Direct host-to-DDR4 burst read/write window (`MAX_PAYLOAD_BYTES = 1472`) |

---

## 2. Directory Structure

```text
boards/xilinx/kcu105/pg047_sgmii_ddr4/
├── ip/           # Xilinx PG047 PCS/PMA IP generation scripts (ENABLE_AN=1 & ENABLE_AN=0)
├── rtl/          # Top-level kcu105.sv integrating SGMII bridge, AXI4 bridge, and BD
├── vivado/       # Block Design (system_bd.tcl), constraints.tcl, build.tcl, and Makefile
├── tb/           # Full-chip UVM testbench (SGMII VIP, AXI4-Lite VIP, Micron DDR4 model, scoreboard)
├── sim/
│   ├── questa/   # Mentor/Siemens QuestaSim UVM scripts & wave.do
│   └── xsim/     # AMD/Xilinx Vivado XSIM UVM scripts & wave.tcl
└── sw/           # Vivado JTAG bring-up (hw_bringup.tcl), Npcap C++ app, and Python generator/verifier
```

---

## 3. Build & Verification Flow

### 3.1 Generate Xilinx IP Cores
```bash
make -C boards/xilinx/kcu105/pg047_sgmii_ddr4/ip
```

### 3.2 Run Full-Chip UVM Regressions (QuestaSim & Vivado XSIM)
Runs `kcu105_ddr4_smoke_test` and `kcu105_ddr4_burst_test` across both `ENABLE_AN=1` and `ENABLE_AN=0`:
```bash
# QuestaSim
make -C boards/xilinx/kcu105/pg047_sgmii_ddr4/sim/questa regress

# Vivado XSIM
make -C boards/xilinx/kcu105/pg047_sgmii_ddr4/sim/xsim regress
```

### 3.3 Synthesize & Generate Vivado Bitstream
```bash
make -C boards/xilinx/kcu105/pg047_sgmii_ddr4/vivado bit
```
Outputs `vivado/build/an1/kcu105.bit` (`ENABLE_AN=1`) and `vivado/build/an0/kcu105.bit` (`ENABLE_AN=0`).

### 3.4 Build Host C++ Application & Bring Up Hardware
See [`sw/README.md`](sw/README.md) for complete JTAG bring-up (`hw_bringup.tcl`), C++ host utility (`kcu105_ddr4_app.exe`), and Python pattern generator/verifier (`kcu105_ddr4_gen.py`) instructions.
