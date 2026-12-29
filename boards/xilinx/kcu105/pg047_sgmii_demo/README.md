# KCU105 PG047 SGMII Ethernet Loopback & Throughput Demo

Full-chip hardware demonstration for the **Xilinx Kintex UltraScale KCU105** evaluation board exercising a **1G SGMII Ethernet** link (Marvell 88E1111 PHY + AMD/Xilinx PG047 1G/2.5G Ethernet PCS/PMA) through `axis_sgmii_bridge` with 32 KB asynchronous TX/RX FIFOs and hardware `XOFF`/`XON` flow control (`EtherType 0x88B5`).

---

## 1. System Architecture

```text
Host PC (kcu105_eth_transport.exe via Npcap Packet.dll)
   │  Layer-2 Ethernet (EtherType 0x88B5, 18B Eth Tunnel Header + up to 1496B payload)
   ▼
Marvell 88E1111 PHY (RJ45 Copper <-> SGMII)
   │
   ▼
axis_sgmii_bridge (PG047 PCS/PMA + GMII-to-AXIS + 32 KB Async FIFOs + XOFF/XON)
   │  8-bit AXI4-Stream Loopback (125 MHz eth_clk)
   └───────────────────────────────────────────────────► Loops RX stream back to TX
```

### AXI4-Lite Control Map (`u1_jtag` JTAG-to-AXI Master)

| Instance | Base Address | Size | Description |
| :--- | :--- | :--- | :--- |
| `u4_gpio` | `0x0000_0000` | 64 KB | Ch1: LEDs & `control[15:0]` loopback; Ch2: `status` (`[28:24]` PB, `[23:20]` SW, `eth_reset_n`, `[15:0]` loopback) |
| `u5` (`axil_mdio_master`) | `0x0000_2000` | 64 KB | Clause-22 MDIO controller for Marvell 88E1111 (`PHY=7`) & PG047 PCS/PMA (`PHY=1`) |
| `u7` (`axis_sgmii_bridge`) | `0x0000_3000` | 64 KB | SGMII bridge control, `ENABLE_AN` strap (`0x303C[31]`), `status_vector`, packet/drop counters |

---

## 2. Directory Structure

```text
boards/xilinx/kcu105/pg047_sgmii_demo/
├── ip/           # Xilinx PG047 PCS/PMA IP generation scripts (ENABLE_AN=1 & ENABLE_AN=0)
├── rtl/          # Top-level kcu105.sv integrating SGMII bridge, MDIO master, and AXI4-Stream loopback
├── vivado/       # Block Design (system_bd.tcl), constraints.tcl, build.tcl, and Makefile
├── tb/           # Full-chip UVM testbench (SGMII VIP, AXI4-Lite VIP, MDIO VIP, scoreboard)
├── sim/
│   ├── questa/   # Mentor/Siemens QuestaSim UVM scripts & wave.do
│   └── xsim/     # AMD/Xilinx Vivado XSIM UVM scripts & wave.tcl
└── sw/           # Vivado JTAG bring-up (hw_bringup.tcl) & Npcap C++ benchmark (kcu105_eth_transport.cpp)
```

---

## 3. Build & Verification Flow

### 3.1 Generate Xilinx IP Cores
```bash
make -C boards/xilinx/kcu105/pg047_sgmii_demo/ip
```

### 3.2 Run Full-Chip UVM Regressions (QuestaSim & Vivado XSIM)
```bash
# QuestaSim
make -C boards/xilinx/kcu105/pg047_sgmii_demo/sim/questa regress

# Vivado XSIM
make -C boards/xilinx/kcu105/pg047_sgmii_demo/sim/xsim regress
```

### 3.3 Synthesize & Generate Vivado Bitstream
```bash
make -C boards/xilinx/kcu105/pg047_sgmii_demo/vivado bit
```

### 3.4 Hardware Bring-Up & Line-Rate Loopback Test
1. **Program the FPGA in Vivado Hardware Manager and initialize the PHY/bridge via JTAG:**
   ```tcl
   source -notrace ../sw/hw_bringup.tcl
   kcu105_bringup
   kcu105_hw_selftest
   ```
2. **Build and run the Npcap C++ loopback benchmark (`sw/`):**
   ```bash
   make -C boards/xilinx/kcu105/pg047_sgmii_demo/sw
   ./boards/xilinx/kcu105/pg047_sgmii_demo/sw/kcu105_eth_transport.exe --list-ifaces
   ./boards/xilinx/kcu105/pg047_sgmii_demo/sw/kcu105_eth_transport.exe --iface "Ethernet" --mb 100
   ```
