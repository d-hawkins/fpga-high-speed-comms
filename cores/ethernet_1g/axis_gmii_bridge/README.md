# AXI4-Stream to GMII Ethernet Tunnel Bridge (`axis_gmii_bridge`)

## Overview
Synthesizable, single-clock (`125 MHz`) **AXI4-Stream <-> GMII Ethernet Tunnel Bridge** with:
* **4-byte Tunnel Sub-Header** (`SOP`, `EOP`, `CTRL` XON/XOFF, 8-bit sequence counter, 16-bit payload length) over custom EtherType `0x88B5`
* **Automatic Fragmentation & Reassembly** for AXI4-Stream packets from `1` byte up to arbitrary multi-kilobyte bursts (`MAX_FRAG_BYTES = 1496`)
* **Store-and-Forward & RX Packet Buffering** via Xilinx `xpm_fifo_axis` (`2048 x 8-bit`)
* **Bidirectional XON / XOFF Flow Control & Watchdog** for oscillator ppm-drift compensation
* **AXI4-Lite Control & Design-for-Test (DFT) Register Bank** (`LOCAL_MAC`, `REMOTE_MAC`, `FLOW_THRESH`, `XOFF_TIMEOUT`, per-reason drop counters `DROP_CRC_CNT`, `DROP_MAC_CNT`, `DROP_TYPE_CNT`, `SEQ_ERR_CNT`, and diagnostic `PASS_BAD_FRAMES -> M_AXIS_TUSER` mode)

## Running Simulations
Copy `xilinx_libs.tcl` from `designs/pg047_sgmii_an/sim/questa/` into `sim/questa/`, then run:
```bash
cd designs/axis_gmii_bridge/sim/questa && make regress
# or
cd designs/axis_gmii_bridge/sim/xsim && make regress
```
