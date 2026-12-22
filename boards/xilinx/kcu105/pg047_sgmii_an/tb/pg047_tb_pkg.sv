`ifndef PG047_TB_PKG_SV
`define PG047_TB_PKG_SV

package pg047_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import mdio_pkg::*;
  import gmii_pkg::*;
  import sgmii_pkg::*;

  `include "pg047_scoreboard.svh"
  `include "pg047_sequences.svh"
  `include "pg047_env.svh"
  `include "pg047_tests.svh"
endpackage

`endif
