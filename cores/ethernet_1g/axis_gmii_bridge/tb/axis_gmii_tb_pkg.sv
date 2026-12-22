`ifndef AXIS_GMII_TB_PKG_SV
`define AXIS_GMII_TB_PKG_SV

package axis_gmii_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axil_pkg::*;
  import axis_pkg::*;
  import gmii_pkg::*;

  `include "axis_gmii_scoreboard.svh"
  `include "axis_gmii_env.svh"
  `include "axis_gmii_sequences.svh"
  `include "axis_gmii_tests.svh"
endpackage

`endif
