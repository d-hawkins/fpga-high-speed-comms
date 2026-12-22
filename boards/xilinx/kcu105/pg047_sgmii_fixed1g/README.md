# Xilinx PG047 1000 Mbps Fixed-Speed SGMII Design Verification (`pg047_sgmii_fixed1g`)

## Overview
SystemVerilog UVM testbench verifying the Xilinx **1G/2.5G Ethernet PCS/PMA or SGMII (PG047)** IP configured in **1000 Mbps Fixed-Speed SGMII over 625 MHz LVDS** mode on a Kintex UltraScale KCU105 (`xcku040-ffva1156-2-e`) with **Auto-Negotiation disabled** and **Management Interface (MDIO) disabled**.

## DUT Configuration
* **Standard:** `SGMII`
* **Physical Interface:** `LVDS` (`625 MHz` differential `refclk625_p/n`, `300 MHz` `refclk300` for `IDELAYCTRL`)
* **Shared Logic:** `Include_Shared_Logic_in_Core`
* **Management Interface:** `false` (no MDIO ports; static `configuration_vector = 5'b00000`)
* **Auto-Negotiation:** `false` (fixed `1000 Mbps` full-duplex; `speed_is_10_100 = 0`, `speed_is_100 = 0`)

## Test Suite
* **`pg047_1000m_test`**: Simultaneous bidirectional (`SGMII -> GMII` and `GMII -> SGMII`) randomized Ethernet traffic at 1000 Mbps without Auto-Negotiation.
* **`pg047_err_inject_test`**: Interleaved bad-FCS (`inject_crc_err`) and error-code (`/V/` `K30.7` and `gmii_tx_er`) propagation and clean recovery verification.
* **`pg047_frame_stress_test`**: Minimum (`64B` wire / `46B` payload) through maximum (`1518B` wire / `1500B` payload) back-to-back frames at minimum `12`-cycle IPG.

## Quick Start
1. **Generate PG047 IP:**
   ```bash
   cd ip && make ip
   ```
2. **Run Regression (QuestaSim or Vivado XSIM):**
   ```bash
   cd ../sim/questa && make regress
   # or
   cd ../sim/xsim && chmod +x compile_ip.sh && make regress
   ```
