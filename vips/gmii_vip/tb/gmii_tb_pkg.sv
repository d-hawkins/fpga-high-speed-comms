`ifndef GMII_TB_PKG_SV
`define GMII_TB_PKG_SV

package gmii_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import gmii_pkg::*;

  `include "gmii_sequences.svh"
  `include "gmii_scoreboard.svh"
  `include "gmii_env.svh"
  `include "gmii_tests.svh"
endpackage

`endif
