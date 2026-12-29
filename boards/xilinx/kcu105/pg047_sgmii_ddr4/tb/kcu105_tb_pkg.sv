`ifndef KCU105_TB_PKG_SV
`define KCU105_TB_PKG_SV

package kcu105_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axi_vip_pkg::*;
  import system_u2_vip_0_pkg::*;
  import axil_pkg::*;
  import xil_axi_pkg::*;
  import mdio_pkg::*;
  import sgmii_pkg::*;
  import axis_tunnel_pkg::*;

  // Address map matching system_bd.tcl
  localparam bit [31:0] GPIO_BASE_ADDR     = 32'h0000_0000;
  localparam bit [31:0] FIREWALL_BASE_ADDR = 32'h0000_1000;
  localparam bit [31:0] MDIO_BASE_ADDR     = 32'h0000_2000;
  localparam bit [31:0] BRIDGE_BASE_ADDR   = 32'h0000_3000;

  // MDIO Slave Addresses
  localparam bit [4:0]  PG047_PHY_ADDR     = 5'd1;
  localparam bit [4:0]  MARVELL_PHY_ADDR   = 5'd7;

  `include "kcu105_scoreboard.svh"
  `include "kcu105_env.svh"
  `include "kcu105_sequences.svh"
  `include "kcu105_tests.svh"
endpackage

`endif
