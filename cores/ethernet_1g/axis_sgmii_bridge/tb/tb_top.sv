`timescale 1ns/1ps

module tb_top #(
  parameter bit ENABLE_AN = 1'b1
);
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axil_pkg::*;
  import axis_pkg::*;
  import mdio_pkg::*;
  import gmii_pkg::*;
  import sgmii_pkg::*;
  import axis_gmii_tb_pkg::*;
  import axis_sgmii_tb_pkg::*;

  // 625 MHz differential reference clock (1.6 ns period -> 800 ps half-period)
  logic refclk625_p;
  logic refclk625_n;
  logic reset;

  initial begin
    refclk625_p = 1'b0;
    forever #800ps refclk625_p = ~refclk625_p;
  end
  assign refclk625_n = ~refclk625_p;

  initial begin
    reset = 1'b1;
    repeat (25) @(posedge refclk625_p);
    reset = 1'b0;
  end

  // Exported 125 MHz clock, synchronous reset, and status from DUT
  logic        clk125_out;
  logic        rst125_n_out;
  logic [15:0] status_vector;
  logic        an_interrupt;

  // ===========================================================================
  // 1. AXI4-Lite Control & DFT Register VIP (clk125_out domain)
  // ===========================================================================
  axil_if #(
    .INST_NAME  ("axil_if"),
    .ADDR_WIDTH (32),
    .DATA_WIDTH (32)
  ) u_axil_if (
    .aclk    (clk125_out),
    .aresetn (rst125_n_out)
  );

  // ===========================================================================
  // 2. Client AXI4-Stream VIPs (S_AXIS Master -> TX, M_AXIS Slave <- RX)
  // ===========================================================================
  axis_if #(
    .INST_NAME   ("s_axis_if"),
    .TDATA_WIDTH (8),
    .TID_WIDTH   (1),
    .TDEST_WIDTH (1),
    .TUSER_WIDTH (1)
  ) u_s_axis_if (
    .aclk    (clk125_out),
    .aresetn (rst125_n_out)
  );

  axis_if #(
    .INST_NAME   ("m_axis_if"),
    .TDATA_WIDTH (8),
    .TID_WIDTH   (1),
    .TDEST_WIDTH (1),
    .TUSER_WIDTH (1)
  ) u_m_axis_if (
    .aclk    (clk125_out),
    .aresetn (rst125_n_out)
  );

  // ===========================================================================
  // 3. MDIO Management VIP (used when ENABLE_AN == 1)
  // ===========================================================================
  mdio_if #(
    .INST_NAME       ("mdio_if"),
    .MDC_HALF_PERIOD (200ns)
  ) u_mdio_if (
    .rst_n (rst125_n_out)
  );

  logic mdio_i;
  logic mdio_o;
  logic mdio_t;

  assign mdio_i         = u_mdio_if.mdio;
  assign u_mdio_if.mdio = (ENABLE_AN && !mdio_t) ? mdio_o : 1'bz;

  // ===========================================================================
  // 4. Serial 1.25 Gbps SGMII VIP Interfaces (RX into DUT, TX out of DUT)
  // ===========================================================================
  sgmii_if #(
    .INST_NAME ("sgmii_rx_if")
  ) u_sgmii_rx_if (
    .clk625_p (refclk625_p),
    .clk625_n (refclk625_n),
    .rst_n    (rst125_n_out)
  );

  sgmii_if #(
    .INST_NAME ("sgmii_tx_if")
  ) u_sgmii_tx_if (
    .clk625_p (refclk625_p),
    .clk625_n (refclk625_n),
    .rst_n    (rst125_n_out)
  );

  // ===========================================================================
  // 5. DUT: Parameterized AXI4-Stream <-> SGMII Bridge (AN vs Fixed-1G)
  // ===========================================================================
  axis_sgmii_bridge #(
    .ENABLE_AN      (ENABLE_AN),
    .MAX_FRAG_BYTES (1496),
    .FIFO_DEPTH     (2048),
    .SIM_MODE       (1)
  ) dut (
    .refclk625_p    (refclk625_p),
    .refclk625_n    (refclk625_n),
    .reset          (reset),
    .signal_detect  (1'b1),

    .clk125_out     (clk125_out),
    .rst125_n_out   (rst125_n_out),
    .status_vector  (status_vector),
    .an_interrupt   (an_interrupt),

    .txp            (u_sgmii_tx_if.serial_p),
    .txn            (u_sgmii_tx_if.serial_n),
    .rxp            (u_sgmii_rx_if.serial_p),
    .rxn            (u_sgmii_rx_if.serial_n),

    .mdc            (u_mdio_if.mdc),
    .mdio_i         (mdio_i),
    .mdio_o         (mdio_o),
    .mdio_t         (mdio_t),
    .phyaddr        (5'd1),

    .s_axil_awaddr  (u_axil_if.awaddr[7:0]),
    .s_axil_awvalid (u_axil_if.awvalid),
    .s_axil_awready (u_axil_if.awready),
    .s_axil_wdata   (u_axil_if.wdata),
    .s_axil_wstrb   (u_axil_if.wstrb),
    .s_axil_wvalid  (u_axil_if.wvalid),
    .s_axil_wready  (u_axil_if.wready),
    .s_axil_bresp   (u_axil_if.bresp),
    .s_axil_bvalid  (u_axil_if.bvalid),
    .s_axil_bready  (u_axil_if.bready),

    .s_axil_araddr  (u_axil_if.araddr[7:0]),
    .s_axil_arvalid (u_axil_if.arvalid),
    .s_axil_arready (u_axil_if.arready),
    .s_axil_rdata   (u_axil_if.rdata),
    .s_axil_rresp   (u_axil_if.rresp),
    .s_axil_rvalid  (u_axil_if.rvalid),
    .s_axil_rready  (u_axil_if.rready),

    .s_axis_tdata   (u_s_axis_if.tdata),
    .s_axis_tvalid  (u_s_axis_if.tvalid),
    .s_axis_tready  (u_s_axis_if.tready),
    .s_axis_tlast   (u_s_axis_if.tlast),
    .s_axis_tuser   (u_s_axis_if.tuser),

    .m_axis_tdata   (u_m_axis_if.tdata),
    .m_axis_tvalid  (u_m_axis_if.tvalid),
    .m_axis_tready  (u_m_axis_if.tready),
    .m_axis_tlast   (u_m_axis_if.tlast),
    .m_axis_tuser   (u_m_axis_if.tuser)
  );

  initial begin
    uvm_config_db#(bit)::set(null, "*", "ENABLE_AN", ENABLE_AN);
    run_test();
  end

endmodule

