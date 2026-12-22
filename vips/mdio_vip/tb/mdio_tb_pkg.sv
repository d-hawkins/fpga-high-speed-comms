`ifndef MDIO_TB_PKG_SV
`define MDIO_TB_PKG_SV

package mdio_tb_pkg;
  import uvm_pkg::*;
  import mdio_pkg::*;
  `include "uvm_macros.svh"

  `include "mdio_scoreboard.svh"
  `include "mdio_sequences.svh"
  `include "mdio_env.svh"
  `include "mdio_tests.svh"
endpackage

`endif
