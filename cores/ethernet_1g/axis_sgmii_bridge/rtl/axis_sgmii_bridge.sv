`timescale 1ns/1ps

module axis_sgmii_bridge #(
  parameter bit ENABLE_AN      = 1'b1,
  parameter int MAX_FRAG_BYTES = 1496,
  parameter int FIFO_DEPTH     = 2048,
  parameter int SIM_MODE       = 0       // 0 for synthesis
) (
  // 625 MHz LVDS Reference Clock & Async Reset
  input  logic        refclk625_p,
  input  logic        refclk625_n,
  input  logic        reset,
  input  logic        signal_detect,

  // Exported 125 MHz Fabric Clock & Synchronous Active-Low Reset (for AXIL & AXIS clients)
  output logic        clk125_out,
  output logic        rst125_n_out,
  output logic [15:0] status_vector,
  output logic        an_interrupt,

  // Serial SGMII LVDS Differential Pairs
  output logic        txp,
  output logic        txn,
  input  logic        rxp,
  input  logic        rxn,

  // MDIO Management Interface (used when ENABLE_AN == 1)
  input  logic        mdc,
  input  logic        mdio_i,
  output logic        mdio_o,
  output logic        mdio_t,
  input  logic [4:0]  phyaddr,

  // AXI4-Lite Control & DFT Statistics Register Interface (clk125_out domain)
  input  logic [7:0]  s_axil_awaddr,
  input  logic        s_axil_awvalid,
  output logic        s_axil_awready,
  input  logic [31:0] s_axil_wdata,
  input  logic [3:0]  s_axil_wstrb,
  input  logic        s_axil_wvalid,
  output logic        s_axil_wready,
  output logic [1:0]  s_axil_bresp,
  output logic        s_axil_bvalid,
  input  logic        s_axil_bready,

  input  logic [7:0]  s_axil_araddr,
  input  logic        s_axil_arvalid,
  output logic        s_axil_arready,
  output logic [31:0] s_axil_rdata,
  output logic [1:0]  s_axil_rresp,
  output logic        s_axil_rvalid,
  input  logic        s_axil_rready,

  // Client AXI4-Stream Slave (TX into SGMII)
  input  logic [7:0]  s_axis_tdata,
  input  logic        s_axis_tvalid,
  output logic        s_axis_tready,
  input  logic        s_axis_tlast,
  input  logic        s_axis_tuser,

  // Client AXI4-Stream Master (RX from SGMII)
  output logic [7:0]  m_axis_tdata,
  output logic        m_axis_tvalid,
  input  logic        m_axis_tready,
  output logic        m_axis_tlast,
  output logic        m_axis_tuser
);

  logic       clk625_out;
  logic       clk312_out;
  logic       rst_125_out;
  logic       mmcm_locked_out;
  logic       idelay_rdy_out;
  logic       sgmii_clk_r;
  logic       sgmii_clk_f;
  logic       sgmii_clk_en;
  logic       gmii_isolate;

  logic [7:0] gmii_txd;
  logic       gmii_tx_en;
  logic       gmii_tx_er;
  logic [7:0] gmii_rxd;
  logic       gmii_rx_dv;
  logic       gmii_rx_er;

  // ===========================================================================
  // 1. AXI4-Stream <-> GMII Tunnel Bridge Core
  // ===========================================================================
  axis_gmii_bridge #(
    .ENABLE_AN      (ENABLE_AN),
    .MAX_FRAG_BYTES (MAX_FRAG_BYTES),
    .FIFO_DEPTH     (FIFO_DEPTH)
  ) u_bridge (
    .clk               (clk125_out),
    .rst_n             (rst125_n_out),

    .s_axil_awaddr     (s_axil_awaddr),
    .s_axil_awvalid    (s_axil_awvalid),
    .s_axil_awready    (s_axil_awready),
    .s_axil_wdata      (s_axil_wdata),
    .s_axil_wstrb      (s_axil_wstrb),
    .s_axil_wvalid     (s_axil_wvalid),
    .s_axil_wready     (s_axil_wready),
    .s_axil_bresp      (s_axil_bresp),
    .s_axil_bvalid     (s_axil_bvalid),
    .s_axil_bready     (s_axil_bready),

    .s_axil_araddr     (s_axil_araddr),
    .s_axil_arvalid    (s_axil_arvalid),
    .s_axil_arready    (s_axil_arready),
    .s_axil_rdata      (s_axil_rdata),
    .s_axil_rresp      (s_axil_rresp),
    .s_axil_rvalid     (s_axil_rvalid),
    .s_axil_rready     (s_axil_rready),

    .s_axis_tdata      (s_axis_tdata),
    .s_axis_tvalid     (s_axis_tvalid),
    .s_axis_tready     (s_axis_tready),
    .s_axis_tlast      (s_axis_tlast),
    .s_axis_tuser      (s_axis_tuser),

    .m_axis_tdata      (m_axis_tdata),
    .m_axis_tvalid     (m_axis_tvalid),
    .m_axis_tready     (m_axis_tready),
    .m_axis_tlast      (m_axis_tlast),
    .m_axis_tuser      (m_axis_tuser),

    .sgmii_clk_en      (sgmii_clk_en),
    .gmii_txd          (gmii_txd),
    .gmii_tx_en        (gmii_tx_en),
    .gmii_tx_er        (gmii_tx_er),
    .gmii_rxd          (gmii_rxd),
    .gmii_rx_dv        (gmii_rx_dv),
    .gmii_rx_er        (gmii_rx_er),

    .sts_an_interrupt  (an_interrupt),
    .sts_status_vector (status_vector)

  );

  // ===========================================================================
  // 2. Xilinx PG047 Synchronous LVDS SGMII PCS/PMA (AN vs Fixed 1G)
  // ===========================================================================
  generate
    if (ENABLE_AN) begin : gen_sgmii_an
      logic speed_is_10_100;
      logic speed_is_100;

      assign rst125_n_out    = (~rst_125_out) && mmcm_locked_out && idelay_rdy_out;
      assign speed_is_10_100 = (status_vector[11:10] === 2'b01) || (status_vector[11:10] === 2'b00);
      assign speed_is_100    = (status_vector[11:10] === 2'b01);

      pg047_sgmii_an_phy
      // synthesis translate_off
      #(
        .EXAMPLE_SIMULATION (SIM_MODE)
      )
      // synthesis translate_on
      u_phy_an (
        .txp                  (txp),
        .txn                  (txn),
        .rxp                  (rxp),
        .rxn                  (rxn),

        .refclk625_p          (refclk625_p),
        .refclk625_n          (refclk625_n),
        .clk125_out           (clk125_out),
        .idelay_rdy_out       (idelay_rdy_out),
        .clk625_out           (clk625_out),
        .clk312_out           (clk312_out),
        .rst_125_out          (rst_125_out),
        .mmcm_locked_out      (mmcm_locked_out),

        .sgmii_clk_r          (sgmii_clk_r),
        .sgmii_clk_f          (sgmii_clk_f),
        .sgmii_clk_en         (sgmii_clk_en),

        .speed_is_10_100      (speed_is_10_100),
        .speed_is_100         (speed_is_100),

        .gmii_txd             (gmii_txd),
        .gmii_tx_en           (gmii_tx_en),
        .gmii_tx_er           (gmii_tx_er),
        .gmii_rxd             (gmii_rxd),
        .gmii_rx_dv           (gmii_rx_dv),
        .gmii_rx_er           (gmii_rx_er),
        .gmii_isolate         (gmii_isolate),

        .mdc                  (mdc),
        .mdio_i               (mdio_i),
        .mdio_o               (mdio_o),
        .mdio_t               (mdio_t),
        .phyaddr              (phyaddr),
        .configuration_vector (5'b00000),
        .configuration_valid  (1'b0),

        .an_interrupt         (an_interrupt),
        .an_adv_config_vector (16'h0000),
        .an_adv_config_val    (1'b0),
        .an_restart_config    (1'b0),

        .status_vector        (status_vector),
        .reset                (reset),
        .signal_detect        (signal_detect)
      );
    end else begin : gen_sgmii_fixed1g
      assign rst125_n_out = (~rst_125_out) && mmcm_locked_out;
      assign mdio_o       = 1'b1;
      assign mdio_t       = 1'b1;
      assign an_interrupt = 1'b0;

      pg047_sgmii_fixed1g_phy
      // synthesis translate_off
      #(
        .EXAMPLE_SIMULATION (SIM_MODE)
      )
      // synthesis translate_on
      u_phy_fixed1g (
        .refclk625_p          (refclk625_p),
        .refclk625_n          (refclk625_n),
        .clk125_out           (clk125_out),
        .clk625_out           (clk625_out),
        .clk312_out           (clk312_out),
        .rst_125_out          (rst_125_out),
        .mmcm_locked_out      (mmcm_locked_out),
        .sgmii_clk_r          (sgmii_clk_r),
        .sgmii_clk_f          (sgmii_clk_f),
        .sgmii_clk_en         (sgmii_clk_en),

        .txp                  (txp),
        .txn                  (txn),
        .rxp                  (rxp),
        .rxn                  (rxn),

        .gmii_txd             (gmii_txd),
        .gmii_tx_en           (gmii_tx_en),
        .gmii_tx_er           (gmii_tx_er),
        .gmii_rxd             (gmii_rxd),
        .gmii_rx_dv           (gmii_rx_dv),
        .gmii_rx_er           (gmii_rx_er),
        .gmii_isolate         (gmii_isolate),

        .configuration_vector (5'b00000),
        .speed_is_10_100      (1'b0),
        .speed_is_100         (1'b0),
        .status_vector        (status_vector),
        .reset                (reset),
        .signal_detect        (signal_detect),
        .idelay_rdy_out       (idelay_rdy_out)
      );
    end
  endgenerate

endmodule

