`ifndef AXI4_BRIDGE_TB_PKG_SV
`define AXI4_BRIDGE_TB_PKG_SV

package axi4_bridge_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axis_pkg::*;
  import axi4_pkg::*;
  import axis_tunnel_pkg::*;

  `include "axi4_bridge_scoreboard.svh"
  `include "axi4_bridge_env.svh"
  `include "axi4_bridge_sequences.svh"
  `include "axi4_bridge_tests.svh"
endpackage

`endif
