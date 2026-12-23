// ----------------------------------------------------------------------------
// axil_mdio_tb_pkg.sv
//
// Testbench package and PHY sideband interface for axil_mdio_master.
// ----------------------------------------------------------------------------

`ifndef AXIL_MDIO_TB_PKG_SV
`define AXIL_MDIO_TB_PKG_SV

package axil_mdio_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axil_pkg::*;
  import mdio_pkg::*;

  // Register Map Constants (matching axil_mdio_master.sv)
  localparam logic [4:0] REG_CTRL_CONFIG   = 5'h00;
  localparam logic [4:0] REG_ADDR_OP       = 5'h04;
  localparam logic [4:0] REG_WR_DATA       = 5'h08;
  localparam logic [4:0] REG_RD_STATUS     = 5'h0C;
  localparam logic [4:0] REG_PHY_CTRL_STAT = 5'h10;

  // CTRL_CONFIG bit positions
  localparam int BIT_CTRL_EN      = 31;
  localparam int BIT_CTRL_C45     = 30;
  localparam int BIT_CTRL_PRE_SUP = 29;

  // RD_STATUS bit positions
  localparam int BIT_STAT_BUSY    = 31;
  localparam int BIT_STAT_DONE    = 30;
  localparam int BIT_STAT_NO_ACK  = 29;

  // PHY_CTRL_STAT bit positions
  localparam int BIT_PHY_RST_N    = 31;
  localparam int BIT_PHY_INT_EN   = 30;
  localparam int BIT_MDIO_IRQ_EN  = 29;
  localparam int BIT_PHY_INT_ACT  = 1;
  localparam int BIT_PHY_INT_STKY = 0;

  // Abstract Sideband Accessor for phy_rst_n, phy_int_n, and irq
  virtual class axil_mdio_sb_accessor extends uvm_object;
    function new(string name = "axil_mdio_sb_accessor");
      super.new(name);
    endfunction

    pure virtual task wait_cycles(int unsigned n);
    pure virtual task wait_reset_done();
    pure virtual task set_phy_int_n(logic val);
    pure virtual function logic get_phy_rst_n();
    pure virtual function logic get_irq();
    pure virtual task wait_irq_level(logic level, int unsigned max_cycles = 50000);
  endclass

  `include "axil_mdio_scoreboard.svh"
  `include "axil_mdio_env.svh"
  `include "axil_mdio_sequences.svh"
  `include "axil_mdio_tests.svh"

endpackage : axil_mdio_tb_pkg

// ----------------------------------------------------------------------------
// Sideband Interface for PHY Reset, PHY Interrupt, and DUT IRQ
// ----------------------------------------------------------------------------
interface axil_mdio_sideband_if #(
  parameter string INST_NAME = "mdio_sb_if"
) (
  input logic aclk,
  input logic aresetn
);
  import uvm_pkg::*;
  import axil_mdio_tb_pkg::*;

  logic phy_rst_n;
  logic phy_int_n = 1'b1; // Active-low open-drain PHY interrupt (deasserted = 1)
  logic irq;

  class concrete_sb_accessor extends axil_mdio_sb_accessor;
    function new(string name = "concrete_sb_accessor");
      super.new(name);
    endfunction

    virtual task wait_cycles(int unsigned n);
      repeat (n) @(posedge aclk);
    endtask

    virtual task wait_reset_done();
      wait (aresetn === 1'b1);
      @(posedge aclk);
    endtask

    virtual task set_phy_int_n(logic val);
      @(posedge aclk);
      phy_int_n <= val;
    endtask

    virtual function logic get_phy_rst_n();
      return phy_rst_n;
    endfunction

    virtual function logic get_irq();
      return irq;
    endfunction

    virtual task wait_irq_level(logic level, int unsigned max_cycles = 50000);
      int unsigned cnt = 0;
      while (irq !== level && cnt < max_cycles) begin
        @(posedge aclk);
        cnt++;
      end
      if (irq !== level) begin
        `uvm_error("SB_TIMEOUT", $sformatf("Timed out waiting for irq == %0b after %0d cycles", level, max_cycles))
      end
    endtask
  endclass

  concrete_sb_accessor sb_acc;
  initial begin
    sb_acc = new($sformatf("%m.sb_acc"));
    uvm_config_db#(axil_mdio_sb_accessor)::set(null, "*", INST_NAME, sb_acc);
    uvm_config_db#(axil_mdio_sb_accessor)::set(null, "*", "sb_acc", sb_acc);
  end

endinterface

`endif
