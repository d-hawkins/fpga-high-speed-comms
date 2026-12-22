`ifndef SGMII_TB_PKG_SV
`define SGMII_TB_PKG_SV

package sgmii_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import sgmii_pkg::*;

  `include "sgmii_sequences.svh"
  `include "sgmii_scoreboard.svh"
  `include "sgmii_env.svh"
  `include "sgmii_tests.svh"
endpackage

`endif
