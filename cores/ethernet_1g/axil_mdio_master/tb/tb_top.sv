// ----------------------------------------------------------------------------
// tb_top.sv
//
// Top-level UVM testbench for axil_mdio_master.
// Bridges AXI4-Lite VIP, MDIO VIP (slave mode), and PHY sideband pins.
// ----------------------------------------------------------------------------

`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axil_pkg::*;
  import mdio_pkg::*;
  import axil_mdio_tb_pkg::*;

  localparam int AXI_ADDR_WIDTH = 5;
  localparam int AXI_DATA_WIDTH = 32;
  localparam time CLK_PERIOD    = 10ns; // 100 MHz s_axi_aclk

  // Clock and Reset
  logic aclk;
  logic aresetn;

  initial begin
    aclk = 1'b0;
    forever #(CLK_PERIOD / 2) aclk = ~aclk;
  end

  initial begin
    aresetn = 1'b0;
    repeat (10) @(posedge aclk);
    aresetn = 1'b1;
  end

  // --------------------------------------------------------------------------
  // VIP & Sideband Interfaces
  // --------------------------------------------------------------------------
  axil_if #(
    .INST_NAME  ("axil_mst_if"),
    .ADDR_WIDTH (AXI_ADDR_WIDTH),
    .DATA_WIDTH (AXI_DATA_WIDTH)
  ) u_axil_if (
    .aclk    (aclk),
    .aresetn (aresetn)
  );

  mdio_if #(
    .INST_NAME       ("mdio_slv_if"),
    .MDC_HALF_PERIOD (20ns)
  ) u_mdio_if (
    .rst_n (aresetn)
  );

  axil_mdio_sideband_if #(
    .INST_NAME ("mdio_sb_if")
  ) u_sb_if (
    .aclk    (aclk),
    .aresetn (aresetn)
  );

  // --------------------------------------------------------------------------
  // DUT Instantiation
  // --------------------------------------------------------------------------
  logic dut_mdc;
  logic dut_mdio_i;
  logic dut_mdio_o;
  logic dut_mdio_t;

  axil_mdio_master #(
    .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
    .AXI_DATA_WIDTH (AXI_DATA_WIDTH)
  ) u_dut (
    .s_axi_aclk    (aclk),
    .s_axi_areset_n(aresetn),

    .s_axi_awaddr  (u_axil_if.awaddr),
    .s_axi_awprot  (u_axil_if.awprot),
    .s_axi_awvalid (u_axil_if.awvalid),
    .s_axi_awready (u_axil_if.awready),

    .s_axi_wdata   (u_axil_if.wdata),
    .s_axi_wstrb   (u_axil_if.wstrb),
    .s_axi_wvalid  (u_axil_if.wvalid),
    .s_axi_wready  (u_axil_if.wready),

    .s_axi_bresp   (u_axil_if.bresp),
    .s_axi_bvalid  (u_axil_if.bvalid),
    .s_axi_bready  (u_axil_if.bready),

    .s_axi_araddr  (u_axil_if.araddr),
    .s_axi_arprot  (u_axil_if.arprot),
    .s_axi_arvalid (u_axil_if.arvalid),
    .s_axi_arready (u_axil_if.arready),

    .s_axi_rdata   (u_axil_if.rdata),
    .s_axi_rresp   (u_axil_if.rresp),
    .s_axi_rvalid  (u_axil_if.rvalid),
    .s_axi_rready  (u_axil_if.rready),

    .mdc           (dut_mdc),
    .mdio_i        (dut_mdio_i),
    .mdio_o        (dut_mdio_o),
    .mdio_t        (dut_mdio_t),
    .phy_rst_n     (u_sb_if.phy_rst_n),
    .phy_int_n     (u_sb_if.phy_int_n),
    .irq           (u_sb_if.irq)
  );

  // --------------------------------------------------------------------------
  // Tri-State Bridge Between DUT and mdio_if (tri1 mdio, wire mdc)
  // --------------------------------------------------------------------------
  assign u_mdio_if.mdc  = dut_mdc;
  assign u_mdio_if.mdio = (!dut_mdio_t) ? dut_mdio_o : 1'bz;
  assign dut_mdio_i     = u_mdio_if.mdio;

  // --------------------------------------------------------------------------
  // UVM Test Start & Watchdog
  // --------------------------------------------------------------------------
  initial begin
    run_test();
  end

  initial begin
    #10ms;
    `uvm_fatal("WATCHDOG", "Global simulation timeout reached (10ms)")
  end

endmodule
