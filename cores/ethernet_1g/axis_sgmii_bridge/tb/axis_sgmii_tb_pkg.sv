`ifndef AXIS_SGMII_TB_PKG_SV
`define AXIS_SGMII_TB_PKG_SV

package axis_sgmii_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axil_pkg::*;
  import axis_pkg::*;
  import mdio_pkg::*;
  import gmii_pkg::*;
  import sgmii_pkg::*;
  import axis_gmii_tb_pkg::*;

  `include "axis_sgmii_sequences.svh"
  `include "axis_sgmii_env.svh"
  `include "axis_sgmii_tests.svh"
endpackage

`endif
