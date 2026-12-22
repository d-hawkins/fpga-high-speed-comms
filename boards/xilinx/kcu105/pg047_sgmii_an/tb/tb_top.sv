`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import mdio_pkg::*;
  import gmii_pkg::*;
  import sgmii_pkg::*;
  import pg047_tb_pkg::*;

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
    repeat (20) @(posedge refclk625_p);
    reset = 1'b0;
  end

  // PG047 Clocks, Resets & Status Signals
  logic        clk125_out;
  logic        clk625_out;
  logic        clk312_out;
  logic        rst_125_out;
  logic        mmcm_locked_out;
  logic        idelay_rdy_out;
  logic        sgmii_clk_r;
  logic        sgmii_clk_f;
  logic        sgmii_clk_en;
  logic        speed_is_10_100;
  logic        speed_is_100;
  logic        gmii_isolate;
  logic        an_interrupt;
  logic [15:0] status_vector;

  wire         gmii_rst_n = (~rst_125_out) && mmcm_locked_out && idelay_rdy_out;
  wire         clk625_out_n = ~clk625_out;

  // Per PG047 Example Design (MAC mode): status_vector[11:10] = 2'b10 (1000M), 2'b01 (100M), 2'b00 (10M)
  assign speed_is_10_100 = (status_vector[11:10] === 2'b01) || (status_vector[11:10] === 2'b00);
  assign speed_is_100    = (status_vector[11:10] === 2'b01);

  // ===========================================================================
  // 1. MDIO VIP Interface & Split MDIO Glue
  // ===========================================================================
  mdio_if #(
    .INST_NAME       ("mdio_if"),
    .MDC_HALF_PERIOD (200ns) // 2.5 MHz standard IEEE 802.3 MDC (safely oversampled by PG047's 125 MHz clock)
  ) u_mdio_if (
    .rst_n (gmii_rst_n)
  );

  logic mdio_i;
  logic mdio_o;
  logic mdio_t;

  assign mdio_i = u_mdio_if.mdio;
  assign u_mdio_if.mdio = mdio_t ? 1'bz : mdio_o;

  // ===========================================================================
  // 2. SGMII VIP Interfaces (RX into PG047, TX out of PG047)
  // ===========================================================================
  sgmii_if #(
    .INST_NAME ("sgmii_rx_if")
  ) u_sgmii_rx_if (
    .clk625_p (refclk625_p),
    .clk625_n (refclk625_n),
    .rst_n    (gmii_rst_n)
  );

  sgmii_if #(
    .INST_NAME ("sgmii_tx_if")
  ) u_sgmii_tx_if (
    .clk625_p (clk625_out),
    .clk625_n (clk625_out_n),
    .rst_n    (gmii_rst_n)
  );

  // ===========================================================================
  // 3. GMII VIP Interfaces (TX into PG047, RX out of PG047)
  // ===========================================================================
  gmii_if #(
    .INST_NAME ("gmii_tx_if")
  ) u_gmii_tx_if (
    .clk    (clk125_out),
    .clk_en (sgmii_clk_en),
    .rst_n  (gmii_rst_n)
  );

  gmii_if #(
    .INST_NAME ("gmii_rx_if")
  ) u_gmii_rx_if (
    .clk    (clk125_out),
    .clk_en (sgmii_clk_en),
    .rst_n  (gmii_rst_n)
  );

  // ===========================================================================
  // 4. Xilinx PG047 Synchronous LVDS SGMII PCS/PMA DUT
  // ===========================================================================
  pg047_sgmii_an_phy #(
    .EXAMPLE_SIMULATION (1)
  ) dut (
    .txp                  (u_sgmii_tx_if.serial_p),
    .txn                  (u_sgmii_tx_if.serial_n),
    .rxp                  (u_sgmii_rx_if.serial_p),
    .rxn                  (u_sgmii_rx_if.serial_n),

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

    .gmii_txd             (u_gmii_tx_if.data),
    .gmii_tx_en           (u_gmii_tx_if.en),
    .gmii_tx_er           (u_gmii_tx_if.er),
    .gmii_rxd             (u_gmii_rx_if.data),
    .gmii_rx_dv           (u_gmii_rx_if.en),
    .gmii_rx_er           (u_gmii_rx_if.er),
    .gmii_isolate         (gmii_isolate),

    .mdc                  (u_mdio_if.mdc),
    .mdio_i               (mdio_i),
    .mdio_o               (mdio_o),
    .mdio_t               (mdio_t),
    .phyaddr              (5'd1),
    .configuration_vector ('0),
    .configuration_valid  (1'b0),

    .an_interrupt         (an_interrupt),
    .an_adv_config_vector ('0),
    .an_adv_config_val    (1'b0),
    .an_restart_config    (1'b0),

    .status_vector        (status_vector),
    .reset                (reset),
    .signal_detect        (1'b1)
  );

  initial begin
    run_test("pg047_1000m_test");
  end

endmodule
