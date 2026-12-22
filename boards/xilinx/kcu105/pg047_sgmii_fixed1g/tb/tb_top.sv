`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  import sgmii_pkg::*;
  import gmii_pkg::*;
  import pg047_tb_pkg::*;

  // ===========================================================================
  // Clock & Reset Generation (KCU105 625 MHz LVDS RefClk)
  // ===========================================================================
  logic refclk625_p = 1'b0;
  logic refclk625_n = 1'b1;
  logic reset       = 1'b1;

  // 625 MHz differential clock (period = 1.6 ns -> half-period = 0.8 ns)
  always #0.8ns begin
    refclk625_p = ~refclk625_p;
    refclk625_n = ~refclk625_n;
  end

  initial begin
    reset = 1'b1;
    #200ns;
    reset = 1'b0;
  end

  // ===========================================================================
  // PG047 Core Clocks, Status, and GMII Signals
  // ===========================================================================
  wire        clk125_out;
  wire        clk625_out;
  wire        clk312_out;
  wire        rst_125_out;
  wire        mmcm_locked_out;
  wire        sgmii_clk_r;
  wire        sgmii_clk_f;
  wire        sgmii_clk_en;
  wire [15:0] status_vector;
  wire        signal_detect;

  wire        txp;
  wire        txn;
  wire        rxp;
  wire        rxn;

  wire [7:0]  gmii_txd;
  wire        gmii_tx_en;
  wire        gmii_tx_er;
  wire [7:0]  gmii_rxd;
  wire        gmii_rx_dv;
  wire        gmii_rx_er;
  wire        gmii_isolate;

  logic       gmii_rst_n;
  always_comb begin
    gmii_rst_n = ~rst_125_out & mmcm_locked_out;
  end

  assign signal_detect = 1'b1;

  // ===========================================================================
  // VIP Interface Instantiations (SGMII RX, SGMII TX, GMII TX, GMII RX)
  // ===========================================================================
  sgmii_if #(.INST_NAME("sgmii_rx_if")) u_sgmii_rx_if (
    .clk625_p (refclk625_p),
    .clk625_n (refclk625_n),
    .rst_n    (gmii_rst_n)
  );
  assign rxp = u_sgmii_rx_if.serial_p;
  assign rxn = u_sgmii_rx_if.serial_n;

  sgmii_if #(.INST_NAME("sgmii_tx_if")) u_sgmii_tx_if (
    .clk625_p (refclk625_p),
    .clk625_n (refclk625_n),
    .rst_n    (gmii_rst_n)
  );
  assign u_sgmii_tx_if.serial_p = txp;
  assign u_sgmii_tx_if.serial_n = txn;

  gmii_if #(.INST_NAME("gmii_tx_if")) u_gmii_tx_if (
    .clk    (clk125_out),
    .clk_en (sgmii_clk_en),
    .rst_n  (gmii_rst_n)
  );
  assign gmii_txd   = u_gmii_tx_if.data;
  assign gmii_tx_en = u_gmii_tx_if.en;
  assign gmii_tx_er = u_gmii_tx_if.er;

  gmii_if #(.INST_NAME("gmii_rx_if")) u_gmii_rx_if (
    .clk    (clk125_out),
    .clk_en (sgmii_clk_en),
    .rst_n  (gmii_rst_n)
  );
  assign u_gmii_rx_if.data = gmii_rxd;
  assign u_gmii_rx_if.en   = gmii_rx_dv;
  assign u_gmii_rx_if.er   = gmii_rx_er;

  // ===========================================================================
  // DUT: Xilinx PG047 1G/2.5G Ethernet PCS/PMA or SGMII (Fixed 1G, No AN/MDIO)
  // ===========================================================================
  pg047_sgmii_fixed1g_phy dut (
    // Transceiver & Reference Clocks
    .refclk625_p           (refclk625_p),
    .refclk625_n           (refclk625_n),
    .clk125_out            (clk125_out),
    .clk625_out            (clk625_out),
    .clk312_out            (clk312_out),
    .rst_125_out           (rst_125_out),
    .mmcm_locked_out       (mmcm_locked_out),
    .sgmii_clk_r           (sgmii_clk_r),
    .sgmii_clk_f           (sgmii_clk_f),
    .sgmii_clk_en          (sgmii_clk_en),

    // Serial LVDS Differential Pairs
    .txp                   (txp),
    .txn                   (txn),
    .rxp                   (rxp),
    .rxn                   (rxn),

    // GMII Client MAC Interface
    .gmii_txd              (gmii_txd),
    .gmii_tx_en            (gmii_tx_en),
    .gmii_tx_er            (gmii_tx_er),
    .gmii_rxd              (gmii_rxd),
    .gmii_rx_dv            (gmii_rx_dv),
    .gmii_rx_er            (gmii_rx_er),
    .gmii_isolate          (gmii_isolate),

    // Static Configuration & Fixed 1000 Mbps Speed Selection (No MDIO/AN)
    .configuration_vector  (5'b00000),
    .speed_is_10_100       (1'b0),
    .speed_is_100          (1'b0),
    .status_vector         (status_vector),
    .reset                 (reset),
    .signal_detect         (signal_detect),
    .idelay_rdy_out        ()
  );

  // ===========================================================================
  // Start UVM Test
  // ===========================================================================
  initial begin
    run_test();
  end

endmodule
