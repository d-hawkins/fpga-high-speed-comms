`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axi_vip_pkg::*;
  import system_u2_vip_0_pkg::*;
  import xil_axi_pkg::*;
  import mdio_pkg::*;
  import sgmii_pkg::*;
  import kcu105_tb_pkg::*;

  parameter bit ENABLE_AN = 1'b1;

  // 1. Board Clocks & Reset
  logic cpu_reset;
  logic clk_125mhz_p;
  logic clk_125mhz_n;
  logic clk_300mhz_p;
  logic clk_300mhz_n;
  logic eth_phy_sgmii_clk_p;
  logic eth_phy_sgmii_clk_n;

  initial begin
    clk_125mhz_p = 1'b0;
    forever #4.0ns clk_125mhz_p = ~clk_125mhz_p;
  end
  assign clk_125mhz_n = ~clk_125mhz_p;

  // 300 MHz DDR4 system reference clock (3.333 ns period -> 1.6665 ns half-period)
  initial begin
    clk_300mhz_p = 1'b0;
    forever #1.6665ns clk_300mhz_p = ~clk_300mhz_p;
  end
  assign clk_300mhz_n = ~clk_300mhz_p;

  wire eth_phy_rst_n;
  initial begin
    eth_phy_sgmii_clk_p = 1'b0;
    forever begin
      #800ps;
      if (eth_phy_rst_n === 1'b1) begin
        eth_phy_sgmii_clk_p = ~eth_phy_sgmii_clk_p;
      end else begin
        eth_phy_sgmii_clk_p = 1'b0;
      end
    end
  end
  assign eth_phy_sgmii_clk_n = ~eth_phy_sgmii_clk_p;

  initial begin
    cpu_reset = 1'b1;
    repeat (32) @(posedge clk_125mhz_p);
    cpu_reset = 1'b0;
  end

  // 2. MDIO & SGMII VIP Interfaces
  mdio_if #(.INST_NAME("mdio_if")) u_mdio_if (.rst_n(eth_phy_rst_n));
  pullup (weak1) u_mdio_pullup (u_mdio_if.mdio);

  sgmii_if #(.INST_NAME("sgmii_rx_if")) u_sgmii_rx_if (
    .clk625_p (eth_phy_sgmii_clk_p),
    .clk625_n (eth_phy_sgmii_clk_n),
    .rst_n    (eth_phy_rst_n)
  );

  sgmii_if #(.INST_NAME("sgmii_tx_if")) u_sgmii_tx_if (
    .clk625_p (eth_phy_sgmii_clk_p),
    .clk625_n (eth_phy_sgmii_clk_n),
    .rst_n    (eth_phy_rst_n)
  );

  // 3. DDR4 SDRAM Interface Wires
  wire        ddr4_reset_n;
  wire        ddr4_ck_t;
  wire        ddr4_ck_c;
  wire        ddr4_cke;
  wire        ddr4_act_n;
  wire        ddr4_odt;
  wire        ddr4_cs_n;
  wire        ddr4_bg;
  wire [1:0]  ddr4_ba;
  wire [16:0] ddr4_adr;
  wire [7:0]  ddr4_dm_n;
  wire [7:0]  ddr4_dqs_t;
  wire [7:0]  ddr4_dqs_c;
  wire [63:0] ddr4_dq;

  // 4. User I/O & UART
  logic [4:0] pb            = 5'b00000;
  logic [3:0] sw            = 4'b0000;
  wire  [7:0] led;
  logic       uart_rx       = 1'b1;
  wire        uart_tx;
  logic       eth_phy_int_n = 1'b1;

  // 5. DUT: KCU105 Top-Level Design
  kcu105 #(
    .SGMII_PHY_ADDR (1'b1),
    .ENABLE_AN      (ENABLE_AN),
    .SIM_MODE       (1)
  ) dut (
    .cpu_reset           (cpu_reset),
    .clk_125mhz_p        (clk_125mhz_p),
    .clk_125mhz_n        (clk_125mhz_n),
    .clk_300mhz_p        (clk_300mhz_p),
    .clk_300mhz_n        (clk_300mhz_n),
    .ddr4_reset_n        (ddr4_reset_n),
    .ddr4_ck_t           (ddr4_ck_t),
    .ddr4_ck_c           (ddr4_ck_c),
    .ddr4_cke            (ddr4_cke),
    .ddr4_act_n          (ddr4_act_n),
    .ddr4_odt            (ddr4_odt),
    .ddr4_cs_n           (ddr4_cs_n),
    .ddr4_bg             (ddr4_bg),
    .ddr4_ba             (ddr4_ba),
    .ddr4_adr            (ddr4_adr),
    .ddr4_dm_n           (ddr4_dm_n),
    .ddr4_dqs_t          (ddr4_dqs_t),
    .ddr4_dqs_c          (ddr4_dqs_c),
    .ddr4_dq             (ddr4_dq),
    .eth_phy_sgmii_clk_p (eth_phy_sgmii_clk_p),
    .eth_phy_sgmii_clk_n (eth_phy_sgmii_clk_n),
    .eth_phy_sgmii_rx_p  (u_sgmii_rx_if.serial_p),
    .eth_phy_sgmii_rx_n  (u_sgmii_rx_if.serial_n),
    .eth_phy_sgmii_tx_p  (u_sgmii_tx_if.serial_p),
    .eth_phy_sgmii_tx_n  (u_sgmii_tx_if.serial_n),
    .eth_phy_rst_n       (eth_phy_rst_n),
    .eth_phy_int_n       (eth_phy_int_n),
    .eth_phy_mdc         (u_mdio_if.mdc),
    .eth_phy_mdio        (u_mdio_if.mdio),
    .pb                  (pb),
    .sw                  (sw),
    .led                 (led),
    .uart_rx             (uart_rx),
    .uart_tx             (uart_tx)
  );

  // 6. Shared KCU105 Micron DDR4 Simulation Model (2 GB, 4 x 16-bit 4Gb)
  kcu105_ddr4 u_ddr4_model (
    .ddr4_reset_n (ddr4_reset_n),
    .ddr4_ck_t    (ddr4_ck_t),
    .ddr4_ck_c    (ddr4_ck_c),
    .ddr4_cke     (ddr4_cke),
    .ddr4_act_n   (ddr4_act_n),
    .ddr4_odt     (ddr4_odt),
    .ddr4_cs_n    (ddr4_cs_n),
    .ddr4_bg      (ddr4_bg),
    .ddr4_ba      (ddr4_ba),
    .ddr4_adr     (ddr4_adr),
    .ddr4_dm_n    (ddr4_dm_n),
    .ddr4_dqs_t   (ddr4_dqs_t),
    .ddr4_dqs_c   (ddr4_dqs_c),
    .ddr4_dq      (ddr4_dq)
  );

  // 7. Xilinx AXI VIP Master Setup & UVM Entry Point
  initial begin
    system_u2_vip_0_passthrough_t                      vip_mst;
    xil_axi_agent_cfg #(system_u2_vip_0_passthrough_t) axi_cfg;

    tb_top.dut.u4.u2_vip.inst.set_master_mode();
    vip_mst = new("vip_mst", tb_top.dut.u4.u2_vip.inst.IF);
    vip_mst.start_master();

    axi_cfg = xil_axi_agent_cfg #(system_u2_vip_0_passthrough_t)::type_id::create("axi_cfg");
    axi_cfg.vip_agent         = vip_mst;
    axi_cfg.expected_role     = XIL_AXI_ROLE_MASTER;
    axi_cfg.expected_protocol = XIL_AXI_PROTOCOL_AXI4LITE;

    uvm_config_db #(xil_axi_agent_cfg #(system_u2_vip_0_passthrough_t))::set(
      null, "uvm_test_top.env.axi_agent*", "cfg", axi_cfg);
    uvm_config_db #(bit)::set(null, "*", "enable_an", ENABLE_AN);
    run_test();
  end

endmodule
