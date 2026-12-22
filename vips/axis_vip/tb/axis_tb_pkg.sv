`ifndef AXIS_TB_PKG_SV
`define AXIS_TB_PKG_SV

package axis_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axis_pkg::*;

  `include "axis_sequences.svh"
  `include "axis_scoreboard.svh"
  `include "axis_env.svh"
  `include "axis_tests.svh"
endpackage

`endif
