`ifndef AXI4_TB_PKG_SV
`define AXI4_TB_PKG_SV

package axi4_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axi4_pkg::*;

  `include "axi4_scoreboard.svh"
  `include "axi4_env.svh"
  `include "axi4_sequences.svh"
  `include "axi4_tests.svh"
endpackage

`endif

