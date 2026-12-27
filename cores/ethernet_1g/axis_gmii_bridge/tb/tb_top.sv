`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  import axil_pkg::*;
  import axis_pkg::*;
  import gmii_pkg::*;
  import axis_gmii_tb_pkg::*;

  // 125 MHz clock (8 ns period) & active-low reset
  logic clk125       = 1'b0;
  logic rst_n        = 1'b0;
  logic sgmii_clk_en = 1'b1;

  always #4ns clk125 = ~clk125;

  initial begin
    rst_n = 1'b0;
    #200ns;
    rst_n = 1'b1;
  end

  // AXI4-Lite Control & DFT Register Interface (reusing vips/axil_vip)
  axil_if #(
    .INST_NAME  ("axil_if"),
    .ADDR_WIDTH (32),
    .DATA_WIDTH (32)
  ) u_axil_if (
    .aclk    (clk125),
    .aresetn (rst_n)
  );

  // S_AXIS Master VIP -> DUT TX Input (8-bit TDATA, 1-bit TUSER)
  axis_if #(
    .INST_NAME   ("s_axis_if"),
    .TDATA_WIDTH (8),
    .TID_WIDTH   (1),
    .TDEST_WIDTH (1),
    .TUSER_WIDTH (1)
  ) u_s_axis_if (
    .aclk    (clk125),
    .aresetn (rst_n)
  );
  wire s_axis_tready;
  assign u_s_axis_if.tready = s_axis_tready;

  // DUT RX Output -> M_AXIS Slave VIP (8-bit TDATA, 1-bit TUSER)
  axis_if #(
    .INST_NAME   ("m_axis_if"),
    .TDATA_WIDTH (8),
    .TID_WIDTH   (1),
    .TDEST_WIDTH (1),
    .TUSER_WIDTH (1)
  ) u_m_axis_if (
    .aclk    (clk125),
    .aresetn (rst_n)
  );
  wire [7:0] m_axis_tdata;
  wire       m_axis_tvalid;
  wire       m_axis_tlast;
  wire       m_axis_tuser;
  assign u_m_axis_if.tdata  = m_axis_tdata;
  assign u_m_axis_if.tvalid = m_axis_tvalid;
  assign u_m_axis_if.tlast  = m_axis_tlast;
  assign u_m_axis_if.tuser  = m_axis_tuser;

  // GMII RX Master VIP -> DUT GMII RX Input
  gmii_if #(.INST_NAME("gmii_rx_if")) u_gmii_rx_if (
    .clk    (clk125),
    .clk_en (sgmii_clk_en),
    .rst_n  (rst_n)
  );

  // DUT GMII TX Output -> GMII TX Monitor VIP
  gmii_if #(.INST_NAME("gmii_tx_if")) u_gmii_tx_if (
    .clk    (clk125),
    .clk_en (sgmii_clk_en),
    .rst_n  (rst_n)
  );
  wire [7:0] gmii_txd;
  wire       gmii_tx_en;
  wire       gmii_tx_er;
  assign u_gmii_tx_if.data = gmii_txd;
  assign u_gmii_tx_if.en   = gmii_tx_en;
  assign u_gmii_tx_if.er   = gmii_tx_er;

  // DUT: AXIS <-> GMII Ethernet Tunnel Bridge
  axis_gmii_bridge #(
    .ENABLE_AN      (1'b0),
    .MAX_FRAG_BYTES (1496),
    .FIFO_DEPTH     (2048)
  ) dut (
    .clk               (clk125),
    .rst_n             (rst_n),

    .s_axil_awaddr     (u_axil_if.awaddr[7:0]),
    .s_axil_awvalid    (u_axil_if.awvalid),
    .s_axil_awready    (u_axil_if.awready),
    .s_axil_wdata      (u_axil_if.wdata),
    .s_axil_wstrb      (u_axil_if.wstrb),
    .s_axil_wvalid     (u_axil_if.wvalid),
    .s_axil_wready     (u_axil_if.wready),
    .s_axil_bresp      (u_axil_if.bresp),
    .s_axil_bvalid     (u_axil_if.bvalid),
    .s_axil_bready     (u_axil_if.bready),

    .s_axil_araddr     (u_axil_if.araddr[7:0]),
    .s_axil_arvalid    (u_axil_if.arvalid),
    .s_axil_arready    (u_axil_if.arready),
    .s_axil_rdata      (u_axil_if.rdata),
    .s_axil_rresp      (u_axil_if.rresp),
    .s_axil_rvalid     (u_axil_if.rvalid),
    .s_axil_rready     (u_axil_if.rready),

    .s_axis_tdata      (u_s_axis_if.tdata),
    .s_axis_tvalid     (u_s_axis_if.tvalid),
    .s_axis_tready     (s_axis_tready),
    .s_axis_tlast      (u_s_axis_if.tlast),
    .s_axis_tuser      (u_s_axis_if.tuser),

    .m_axis_tdata      (m_axis_tdata),
    .m_axis_tvalid     (m_axis_tvalid),
    .m_axis_tready     (u_m_axis_if.tready),
    .m_axis_tlast      (m_axis_tlast),
    .m_axis_tuser      (m_axis_tuser),

    .sgmii_clk_en      (sgmii_clk_en),
    .gmii_txd          (gmii_txd),
    .gmii_tx_en        (gmii_tx_en),
    .gmii_tx_er        (gmii_tx_er),
    .gmii_rxd          (u_gmii_rx_if.data),
    .gmii_rx_dv        (u_gmii_rx_if.en),
    .gmii_rx_er        (u_gmii_rx_if.er),

    .sts_an_interrupt  (1'b1),
    .sts_status_vector (16'h388B)
  );

  initial begin
    run_test();
  end

endmodule
