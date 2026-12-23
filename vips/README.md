# SystemVerilog UVM Verification IPs (`vips/`)

This directory contains reusable, vendor-agnostic UVM 1.2 Verification IPs designed for dual-simulator compatibility (**Siemens QuestaSim** and **AMD Vivado XSIM**).

## Available VIPs

| VIP Directory | Protocol / Standard | Supported Modes | Key Features |
| :--- | :--- | :--- | :--- |
| **`axil_vip/`** | AMBA AXI4-Lite | Master, Slave, Monitor | Decoupled AW/W/B and AR/R channels, configurable wait states, associative slave memory model. |
| **`axis_vip/`** | AMBA AXI4-Stream | Master, Slave, Monitor | Back-to-back 1-beat/clock streaming, configurable idle bubbles, randomized `TREADY` backpressure. |
| **`mdio_vip/`** | IEEE 802.3 MDIO | Master, Monitor | Clause 22 (`ST=01`) and Clause 45 (`ST=00`) frames, programmable preamble and `MDC` period. |
| **`gmii_vip/`** | IEEE 802.3 GMII | Master, Monitor | 10/100/1000 Mbps (`clk_en` gated), automatic preamble/SFD/CRC-32, CRC & `gmii_er` error injection. |
| **`sgmii_vip/`** | Cisco/IEEE SGMII | Master (PHY), Monitor | 1.25 Gbps DDR serialization, full running-disparity 8B/10B codec, Clause 37 Auto-Negotiation (`/C1/C2/`). |

## Architecture Pattern
Each VIP encapsulates its SystemVerilog `interface` using an abstract **`*_accessor`** class registered in `uvm_config_db` under its instance name (`INST_NAME`). Multi-driver bus signals are declared as `wire` and gated via internal driver-enable flags to prevent multi-driver `X` contention.

## Running Unit Regressions
From any VIP's simulation directory:
```bash
cd vips/axis_vip/sim/questa && make regress
# or
cd vips/axis_vip/sim/xsim && make regress
```
