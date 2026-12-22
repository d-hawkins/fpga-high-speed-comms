`ifndef AXIL_TB_PKG_SV
`define AXIL_TB_PKG_SV

package axil_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axil_pkg::*;

  `include "axil_scoreboard.svh"
  `include "axil_env.svh"
  `include "axil_sequences.svh"
  `include "axil_tests.svh"
endpackage

`endif
