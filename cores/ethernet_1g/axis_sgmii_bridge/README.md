# Parameterized AXI4-Stream to SGMII Ethernet Tunnel Bridge (`axis_sgmii_bridge`)

## Overview
Synthesizable KCU105 (`xcku040-ffva1156-2-e`) **AXI4-Stream <-> 1.25 Gbps LVDS SGMII Bridge** parameterized by `ENABLE_AN`:
* **`ENABLE_AN = 1`**: Instantiates Xilinx PG047 (`pg047_sgmii_an_phy`) with IEEE 802.3 Clause 37 Auto-Negotiation, MDIO management, and 10/100/1000 Mbps speed gating.
* **`ENABLE_AN = 0`**: Instantiates Xilinx PG047 (`pg047_sgmii_fixed1g_phy`) in fixed 1000 Mbps SGMII mode without MDIO or Auto-Negotiation overhead.

## Running Full Regressions (Both `ENABLE_AN=1` and `ENABLE_AN=0`)
```bash
cd designs/axis_sgmii_bridge/sim/questa && make regress
# or
cd designs/axis_sgmii_bridge/sim/xsim && make regress
```
