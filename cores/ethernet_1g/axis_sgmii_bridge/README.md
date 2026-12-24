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

## Questasim 'make regress' Console Output

~~~
[ ... deleted the build messages ... ]
=== QuestaSim build/compile time: 4s ===
=== [VENDOR=xilinx ENABLE_AN=1] Running axis_sgmii_smoke_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 621404000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 41s
=== [VENDOR=xilinx ENABLE_AN=1] Running axis_sgmii_size_sweep_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 685196000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=8, Fail=0, Unmatched=0] | RX_Pkts [Pass=5, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 40s
=== [VENDOR=xilinx ENABLE_AN=1] Running axis_sgmii_backpressure_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 656932000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=6, Fail=0, Unmatched=0] | RX_Pkts [Pass=6, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 43s
=== [VENDOR=xilinx ENABLE_AN=1] Running axis_sgmii_flow_ctrl_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 627668000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 34s
=== [VENDOR=xilinx ENABLE_AN=1] Running axis_sgmii_err_inject_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 627612000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=0, Fail=0, Unmatched=0] | RX_Pkts [Pass=3, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 34s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_smoke_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 3708000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 15s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_size_sweep_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 67484000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=8, Fail=0, Unmatched=0] | RX_Pkts [Pass=5, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 12s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_backpressure_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 39236000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=6, Fail=0, Unmatched=0] | RX_Pkts [Pass=6, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 10s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_flow_ctrl_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 9972000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 8s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_err_inject_test ===
# UVM_INFO ../../../axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(292) @ 9900000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=0, Fail=0, Unmatched=0] | RX_Pkts [Pass=3, Fail=0, Unmatched=0]
# UVM_ERROR :    0
# UVM_FATAL :    0
# [SCB_REPORT]     1
Elapsed: 9s
make[1]: Leaving directory '/c/github/fpga-high-speed-comms/cores/ethernet_1g/axis_sgmii_bridge/sim/questa'
=== Total QuestaSim regression time: 269s ===
~~~

## XSIM 'make regress' Console Output

~~~
[ ... deleted the build messages ... ]
=== XSIM build/elaboration (tb_top_xilinx_an0_sim) time: 41s ===
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_smoke_test ===
UVM_INFO C:/github/fpga-high-speed-comms/cores/ethernet_1g/axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(294) @ 3708000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
UVM_ERROR :    0
UVM_FATAL :    0
[SCB_REPORT]     1
Elapsed: 22s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_size_sweep_test ===
UVM_INFO C:/github/fpga-high-speed-comms/cores/ethernet_1g/axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(294) @ 67484000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=8, Fail=0, Unmatched=0] | RX_Pkts [Pass=5, Fail=0, Unmatched=0]
UVM_ERROR :    0
UVM_FATAL :    0
[SCB_REPORT]     1
Elapsed: 35s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_backpressure_test ===
UVM_INFO C:/github/fpga-high-speed-comms/cores/ethernet_1g/axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(294) @ 39108000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=6, Fail=0, Unmatched=0] | RX_Pkts [Pass=6, Fail=0, Unmatched=0]
UVM_ERROR :    0
UVM_FATAL :    0
[SCB_REPORT]     1
Elapsed: 25s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_flow_ctrl_test ===
UVM_INFO C:/github/fpga-high-speed-comms/cores/ethernet_1g/axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(294) @ 9972000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=1, Fail=0, Unmatched=0] | RX_Pkts [Pass=1, Fail=0, Unmatched=0]
UVM_ERROR :    0
UVM_FATAL :    0
[SCB_REPORT]     1
Elapsed: 20s
=== [VENDOR=xilinx ENABLE_AN=0] Running axis_sgmii_err_inject_test ===
UVM_INFO C:/github/fpga-high-speed-comms/cores/ethernet_1g/axis_gmii_bridge/tb/axis_gmii_scoreboard.svh(294) @ 9900000: uvm_test_top.env.scoreboard [SCB_REPORT] AXIS-GMII Bridge Summary: TX_Frames [Pass=0, Fail=0, Unmatched=0] | RX_Pkts [Pass=3, Fail=0, Unmatched=0]
UVM_ERROR :    0
UVM_FATAL :    0
[SCB_REPORT]     1
Elapsed: 22s
make[1]: Leaving directory '/c/github/fpga-high-speed-comms/cores/ethernet_1g/axis_sgmii_bridge/sim/xsim'
=== Total XSIM regression time: 560s ===
~~~
