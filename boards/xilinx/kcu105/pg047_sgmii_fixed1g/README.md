# KCU105 PG047 LVDS SGMII Fixed 1000 Mbps (`pg047_sgmii_fixed1g`)

## Overview
Standalone IP generation and UVM verification environment for the **AMD/Xilinx 1G/2.5G Ethernet PCS/PMA or SGMII (PG047)** core configured for **Fixed 1000 Mbps** operation on the **Kintex UltraScale KCU105** (`xcku040-ffva1156-2-e`):
* **Physical Interface**: Synchronous LVDS (`625 MHz` differential `refclk625_p/n`, `Include_Shared_Logic_in_Core`).
* **Mode**: SGMII MAC Mode locked to `1000 Mbps` full-duplex (`Auto_Negotiation = false`, `Management_Interface = false`), eliminating MDIO configuration overhead.

## Generating the IP & Running Regressions
1. **Generate the Vivado IP (`pg047_sgmii_fixed1g_phy`)**:
   ```bash
   cd boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip
   vivado -mode batch -source gen_ip.tcl
   ```
2. **Run UVM Regressions (QuestaSim or Vivado XSIM)**:
   ```bash
   cd ../sim/questa && make regress
   # or
   cd ../sim/xsim && make regress
   ```
