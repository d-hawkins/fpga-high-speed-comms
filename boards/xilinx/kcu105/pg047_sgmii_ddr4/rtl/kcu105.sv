`timescale 1ns/1ps

module kcu105 #(
	parameter bit SGMII_PHY_ADDR = 1'b1,
	parameter bit ENABLE_AN      = 1'b1,
	parameter int MAX_FRAG_BYTES = 1496,
	parameter int FIFO_DEPTH     = 32768,
	parameter int SIM_MODE       = 0
) (
	// Reset
	input         cpu_reset,

	// 125 MHz System Clock
	input         clk_125mhz_p,
	input         clk_125mhz_n,

	// 300 MHz DDR4 System Clock
	input         clk_300mhz_p,
	input         clk_300mhz_n,

	// DDR4 SDRAM Interface (2 GB 64-bit SODIMM)
	output        ddr4_reset_n,
	output        ddr4_ck_t,
	output        ddr4_ck_c,
	output        ddr4_cke,
	output        ddr4_act_n,
	output        ddr4_odt,
	output        ddr4_cs_n,
	output        ddr4_bg,
	output [1:0]  ddr4_ba,
	output [16:0] ddr4_adr,
	inout  [7:0]  ddr4_dm_n,
	inout  [7:0]  ddr4_dqs_t,
	inout  [7:0]  ddr4_dqs_c,
	inout  [63:0] ddr4_dq,

	// Ethernet PHY SGMII & MDIO
	input         eth_phy_sgmii_clk_p,
	input         eth_phy_sgmii_clk_n,
	input         eth_phy_sgmii_rx_p,
	input         eth_phy_sgmii_rx_n,
	output        eth_phy_sgmii_tx_p,
	output        eth_phy_sgmii_tx_n,
	output        eth_phy_rst_n,
	input         eth_phy_int_n,
	output        eth_phy_mdc,
	inout         eth_phy_mdio,

	// User I/O
	input  [4:0]  pb,
	input  [3:0]  sw,
	output [7:0]  led,
	input         uart_rx,
	output        uart_tx
);

	localparam real CLK_125MHZ_FREQUENCY = 125.0e6;
	localparam real BLINK_PERIOD         = 0.5;
	localparam integer WIDTH = $clog2(integer'(CLK_125MHZ_FREQUENCY*BLINK_PERIOD))+7;

	wire clk_in;
	wire clk;
	wire reset_n;

	logic [WIDTH-1:0] count;

	wire  [31:0] control;
	logic [31:0] status;

	wire eth_clk;
	wire eth_reset_n;
	wire ddr4_calib_complete;

	wire [15:0] eth_status_vector;
	wire        eth_an_interrupt;

	// MDIO signals
	wire mdc, mdio_i, mdio_o, mdio_t;
	wire eth_phy_mdio_i, eth_phy_mdio_o, eth_phy_mdio_t;
	wire sgmii_phy_mdc, sgmii_phy_mdio_i, sgmii_phy_mdio_o, sgmii_phy_mdio_t;

	// AXI4-Lite MDIO Controller
	wire        s0_axil_awready, s0_axil_awvalid;
	wire [2:0]  s0_axil_awprot;
	wire [4:0]  s0_axil_awaddr;
	wire        s0_axil_wready, s0_axil_wvalid;
	wire [3:0]  s0_axil_wstrb;
	wire [31:0] s0_axil_wdata;
	wire        s0_axil_bready, s0_axil_bvalid;
	wire [1:0]  s0_axil_bresp;
	wire        s0_axil_arready, s0_axil_arvalid;
	wire [2:0]  s0_axil_arprot;
	wire [4:0]  s0_axil_araddr;
	wire        s0_axil_rready, s0_axil_rvalid;
	wire [31:0] s0_axil_rdata;
	wire [1:0]  s0_axil_rresp;

	// AXI4-Lite SGMII Bridge Controller
	wire        s1_axil_awready, s1_axil_awvalid;
	wire [2:0]  s1_axil_awprot;
	wire [7:0]  s1_axil_awaddr;
	wire        s1_axil_wready, s1_axil_wvalid;
	wire [3:0]  s1_axil_wstrb;
	wire [31:0] s1_axil_wdata;
	wire        s1_axil_bready, s1_axil_bvalid;
	wire [1:0]  s1_axil_bresp;
	wire        s1_axil_arready, s1_axil_arvalid;
	wire [2:0]  s1_axil_arprot;
	wire [7:0]  s1_axil_araddr;
	wire        s1_axil_rready, s1_axil_rvalid;
	wire [31:0] s1_axil_rdata;
	wire [1:0]  s1_axil_rresp;

	// Ethernet <-> AXI4 Bridge AXI4-Stream wires (125 MHz eth_clk)
	wire [7:0]  eth_rx_tdata;
	wire        eth_rx_tvalid, eth_rx_tready, eth_rx_tlast, eth_rx_tuser;
	wire [7:0]  eth_tx_tdata;
	wire        eth_tx_tvalid, eth_tx_tready, eth_tx_tlast, eth_tx_tuser;

	// AXI4 Full Master wires (axis_axi4_bridge -> system/s_ddr_axi)
	wire [3:0]  ddr_axi_awid;
	wire [31:0] ddr_axi_awaddr;
	wire [7:0]  ddr_axi_awlen;
	wire [2:0]  ddr_axi_awsize;
	wire [1:0]  ddr_axi_awburst;
	wire [3:0]  ddr_axi_awcache;
	wire [2:0]  ddr_axi_awprot;
	wire        ddr_axi_awvalid, ddr_axi_awready;
	wire [63:0] ddr_axi_wdata;
	wire [7:0]  ddr_axi_wstrb;
	wire        ddr_axi_wlast, ddr_axi_wvalid, ddr_axi_wready;
	wire [3:0]  ddr_axi_bid;
	wire [1:0]  ddr_axi_bresp;
	wire        ddr_axi_bvalid, ddr_axi_bready;
	wire [3:0]  ddr_axi_arid;
	wire [31:0] ddr_axi_araddr;
	wire [7:0]  ddr_axi_arlen;
	wire [2:0]  ddr_axi_arsize;
	wire [1:0]  ddr_axi_arburst;
	wire [3:0]  ddr_axi_arcache;
	wire [2:0]  ddr_axi_arprot;
	wire        ddr_axi_arvalid, ddr_axi_arready;
	wire [3:0]  ddr_axi_rid;
	wire [63:0] ddr_axi_rdata;
	wire [1:0]  ddr_axi_rresp;
	wire        ddr_axi_rlast, ddr_axi_rvalid, ddr_axi_rready;

	IBUFDS u1 (.I(clk_125mhz_p), .IB(clk_125mhz_n), .O(clk_in));
	BUFG   u2 (.I(clk_in), .O(clk));

	xpm_cdc_async_rst #(
		.DEST_SYNC_FF    (2),
		.INIT_SYNC_FF    (0),
		.RST_ACTIVE_HIGH (0)
	) u3 (
		.src_arst  (~cpu_reset),
		.dest_clk  (clk),
		.dest_arst (reset_n)
	);

	always_ff @(negedge reset_n or posedge clk) begin
		if (~reset_n) count <= '0;
		else          count <= count + 1;
	end

	assign uart_tx = uart_rx;

	system u4 (
		.reset_n             (reset_n),
		.clk                 (clk),
		.control             (control),
		.status              (status),

		// DDR4 300 MHz clock, reset, pins & calibration status
		.ddr_sys_clk_clk_p   (clk_300mhz_p),
		.ddr_sys_clk_clk_n   (clk_300mhz_n),
		.ddr_sys_rst         (cpu_reset),
		.ddr4_calib_complete (ddr4_calib_complete),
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

		// DDR4 AXI4 Full Slave port (clocked by eth_clk 125 MHz)
		.s_ddr_axi_clk       (eth_clk),
		.s_ddr_axi_reset_n   (eth_reset_n),
		.s_ddr_axi_awid      (ddr_axi_awid),
		.s_ddr_axi_awaddr    (ddr_axi_awaddr),
		.s_ddr_axi_awlen     (ddr_axi_awlen),
		.s_ddr_axi_awsize    (ddr_axi_awsize),
		.s_ddr_axi_awburst   (ddr_axi_awburst),
		.s_ddr_axi_awcache   (ddr_axi_awcache),
		.s_ddr_axi_awprot    (ddr_axi_awprot),
		.s_ddr_axi_awvalid   (ddr_axi_awvalid),
		.s_ddr_axi_awready   (ddr_axi_awready),
		.s_ddr_axi_wdata     (ddr_axi_wdata),
		.s_ddr_axi_wstrb     (ddr_axi_wstrb),
		.s_ddr_axi_wlast     (ddr_axi_wlast),
		.s_ddr_axi_wvalid    (ddr_axi_wvalid),
		.s_ddr_axi_wready    (ddr_axi_wready),
		.s_ddr_axi_bid       (ddr_axi_bid),
		.s_ddr_axi_bresp     (ddr_axi_bresp),
		.s_ddr_axi_bvalid    (ddr_axi_bvalid),
		.s_ddr_axi_bready    (ddr_axi_bready),
		.s_ddr_axi_arid      (ddr_axi_arid),
		.s_ddr_axi_araddr    (ddr_axi_araddr),
		.s_ddr_axi_arlen     (ddr_axi_arlen),
		.s_ddr_axi_arsize    (ddr_axi_arsize),
		.s_ddr_axi_arburst   (ddr_axi_arburst),
		.s_ddr_axi_arcache   (ddr_axi_arcache),
		.s_ddr_axi_arprot    (ddr_axi_arprot),
		.s_ddr_axi_arvalid   (ddr_axi_arvalid),
		.s_ddr_axi_arready   (ddr_axi_arready),
		.s_ddr_axi_rid       (ddr_axi_rid),
		.s_ddr_axi_rdata     (ddr_axi_rdata),
		.s_ddr_axi_rresp     (ddr_axi_rresp),
		.s_ddr_axi_rlast     (ddr_axi_rlast),
		.s_ddr_axi_rvalid    (ddr_axi_rvalid),
		.s_ddr_axi_rready    (ddr_axi_rready),

		// AXI4-Lite Master#0 -> MDIO Controller
		.m0_axi_awready      (s0_axil_awready),
		.m0_axi_awvalid      (s0_axil_awvalid),
		.m0_axi_awprot       (s0_axil_awprot),
		.m0_axi_awaddr       (s0_axil_awaddr),
		.m0_axi_wready       (s0_axil_wready),
		.m0_axi_wvalid       (s0_axil_wvalid),
		.m0_axi_wstrb        (s0_axil_wstrb),
		.m0_axi_wdata        (s0_axil_wdata),
		.m0_axi_bready       (s0_axil_bready),
		.m0_axi_bvalid       (s0_axil_bvalid),
		.m0_axi_bresp        (s0_axil_bresp),
		.m0_axi_arready      (s0_axil_arready),
		.m0_axi_arvalid      (s0_axil_arvalid),
		.m0_axi_arprot       (s0_axil_arprot),
		.m0_axi_araddr       (s0_axil_araddr),
		.m0_axi_rready       (s0_axil_rready),
		.m0_axi_rvalid       (s0_axil_rvalid),
		.m0_axi_rdata        (s0_axil_rdata),
		.m0_axi_rresp        (s0_axil_rresp),

		// AXI4-Lite Master#1 -> SGMII Controller
		.m1_axi_reset_n      (eth_reset_n),
		.m1_axi_clk          (eth_clk),
		.m1_axi_awready      (s1_axil_awready),
		.m1_axi_awvalid      (s1_axil_awvalid),
		.m1_axi_awprot       (s1_axil_awprot),
		.m1_axi_awaddr       (s1_axil_awaddr),
		.m1_axi_wready       (s1_axil_wready),
		.m1_axi_wvalid       (s1_axil_wvalid),
		.m1_axi_wstrb        (s1_axil_wstrb),
		.m1_axi_wdata        (s1_axil_wdata),
		.m1_axi_bready       (s1_axil_bready),
		.m1_axi_bvalid       (s1_axil_bvalid),
		.m1_axi_bresp        (s1_axil_bresp),
		.m1_axi_arready      (s1_axil_arready),
		.m1_axi_arvalid      (s1_axil_arvalid),
		.m1_axi_arprot       (s1_axil_arprot),
		.m1_axi_araddr       (s1_axil_araddr),
		.m1_axi_rready       (s1_axil_rready),
		.m1_axi_rvalid       (s1_axil_rvalid),
		.m1_axi_rdata        (s1_axil_rdata),
		.m1_axi_rresp        (s1_axil_rresp)
	);
	// Status readback:
	// [28:24] pb[4:0], [23:20] sw[3:0], [17] ddr4_calib_complete, [16] eth_reset_n, [15:0] control[15:0]
	assign status = {
		3'h0,
		pb,
		sw,
		2'h0,
		ddr4_calib_complete,
		eth_reset_n,
		control[15:0]
	};

	assign led = control[8] ? control[7:0] : count[WIDTH-1 -: 8];

	axil_mdio_master #(
		.AXI_ADDR_WIDTH (5),
		.AXI_DATA_WIDTH (32)
	) u5 (
		.s_axi_areset_n (reset_n),
		.s_axi_aclk     (clk),
		.s_axi_awaddr   (s0_axil_awaddr),
		.s_axi_awprot   (s0_axil_awprot),
		.s_axi_awvalid  (s0_axil_awvalid),
		.s_axi_awready  (s0_axil_awready),
		.s_axi_wdata    (s0_axil_wdata),
		.s_axi_wstrb    (s0_axil_wstrb),
		.s_axi_wvalid   (s0_axil_wvalid),
		.s_axi_wready   (s0_axil_wready),
		.s_axi_bresp    (s0_axil_bresp),
		.s_axi_bvalid   (s0_axil_bvalid),
		.s_axi_bready   (s0_axil_bready),
		.s_axi_araddr   (s0_axil_araddr),
		.s_axi_arprot   (s0_axil_arprot),
		.s_axi_arvalid  (s0_axil_arvalid),
		.s_axi_arready  (s0_axil_arready),
		.s_axi_rdata    (s0_axil_rdata),
		.s_axi_rresp    (s0_axil_rresp),
		.s_axi_rvalid   (s0_axil_rvalid),
		.s_axi_rready   (s0_axil_rready),
		.mdc            (mdc),
		.mdio_i         (mdio_i),
		.mdio_o         (mdio_o),
		.mdio_t         (mdio_t),
		.phy_rst_n      (eth_phy_rst_n),
		.phy_int_n      (eth_phy_int_n),
		.irq            ()
	);

	assign eth_phy_mdc    = mdc;
	assign eth_phy_mdio_i = mdio_o;
	assign eth_phy_mdio_t = mdio_t;

	IOBUF u6 (
		.O  (eth_phy_mdio_o),
		.I  (eth_phy_mdio_i),
		.T  (eth_phy_mdio_t),
		.IO (eth_phy_mdio)
	);

	generate
		if (ENABLE_AN) begin : gen_sgmii_mdio
			assign sgmii_phy_mdc    = mdc;
			assign sgmii_phy_mdio_i = mdio_o;
			assign mdio_i           = eth_phy_mdio_o &&
				(sgmii_phy_mdio_t ? 1'b1 : sgmii_phy_mdio_o);
		end else begin : gen_no_sgmii_mdio
			assign sgmii_phy_mdc    = 1'b0;
			assign sgmii_phy_mdio_i = 1'b1;
			assign mdio_i           = eth_phy_mdio_o;
		end
	endgenerate

	axis_sgmii_bridge #(
		.ENABLE_AN      (ENABLE_AN),
		.MAX_FRAG_BYTES (MAX_FRAG_BYTES),
		.FIFO_DEPTH     (FIFO_DEPTH),
		.SIM_MODE       (SIM_MODE)
	) u7 (
		.refclk625_p    (eth_phy_sgmii_clk_p),
		.refclk625_n    (eth_phy_sgmii_clk_n),
		.reset          (cpu_reset),
		.signal_detect  (1'b1),
		.clk125_out     (eth_clk),
		.rst125_n_out   (eth_reset_n),
		.status_vector  (eth_status_vector),
		.an_interrupt   (eth_an_interrupt),
		.txp            (eth_phy_sgmii_tx_p),
		.txn            (eth_phy_sgmii_tx_n),
		.rxp            (eth_phy_sgmii_rx_p),
		.rxn            (eth_phy_sgmii_rx_n),
		.mdc            (sgmii_phy_mdc),
		.mdio_i         (sgmii_phy_mdio_i),
		.mdio_o         (sgmii_phy_mdio_o),
		.mdio_t         (sgmii_phy_mdio_t),
		.phyaddr        (5'(SGMII_PHY_ADDR)),
		.s_axil_awaddr  (s1_axil_awaddr),
		.s_axil_awvalid (s1_axil_awvalid),
		.s_axil_awready (s1_axil_awready),
		.s_axil_wdata   (s1_axil_wdata),
		.s_axil_wstrb   (s1_axil_wstrb),
		.s_axil_wvalid  (s1_axil_wvalid),
		.s_axil_wready  (s1_axil_wready),
		.s_axil_bresp   (s1_axil_bresp),
		.s_axil_bvalid  (s1_axil_bvalid),
		.s_axil_bready  (s1_axil_bready),
		.s_axil_araddr  (s1_axil_araddr),
		.s_axil_arvalid (s1_axil_arvalid),
		.s_axil_arready (s1_axil_arready),
		.s_axil_rdata   (s1_axil_rdata),
		.s_axil_rresp   (s1_axil_rresp),
		.s_axil_rvalid  (s1_axil_rvalid),
		.s_axil_rready  (s1_axil_rready),
		.s_axis_tdata   (eth_tx_tdata),
		.s_axis_tvalid  (eth_tx_tvalid),
		.s_axis_tready  (eth_tx_tready),
		.s_axis_tlast   (eth_tx_tlast),
		.s_axis_tuser   (eth_tx_tuser),
		.m_axis_tdata   (eth_rx_tdata),
		.m_axis_tvalid  (eth_rx_tvalid),
		.m_axis_tready  (eth_rx_tready),
		.m_axis_tlast   (eth_rx_tlast),
		.m_axis_tuser   (eth_rx_tuser)
	);

	// AXI4-Stream Tunnel to AXI4 Full Bridge (Host -> KCU105 2 GB DDR4 @ 0x0000_0000..0x7FFF_FFFF)
	axis_axi4_bridge #(
		.ENABLE_MASTER     (1'b1),
		.ENABLE_SLAVE      (1'b0),
		.MAX_PAYLOAD_BYTES (1472),
		.M_AXI_ADDR_WIDTH  (32),
		.M_AXI_DATA_WIDTH  (64),
		.M_AXI_ID_WIDTH    (4),
		.M_ADDR_BASE       (64'h0000_0000_0000_0000),
		.M_ADDR_SIZE       (64'h0000_0000_8000_0000)
	) u8 (
		.aclk              (eth_clk),
		.aresetn           (eth_reset_n),
		.s_axis_eth_tdata  (eth_rx_tdata),
		.s_axis_eth_tvalid (eth_rx_tvalid),
		.s_axis_eth_tready (eth_rx_tready),
		.s_axis_eth_tlast  (eth_rx_tlast),
		.s_axis_eth_tuser  (eth_rx_tuser),
		.m_axis_eth_tdata  (eth_tx_tdata),
		.m_axis_eth_tvalid (eth_tx_tvalid),
		.m_axis_eth_tready (eth_tx_tready),
		.m_axis_eth_tlast  (eth_tx_tlast),
		.m_axis_eth_tuser  (eth_tx_tuser),

		.m_axi_awid        (ddr_axi_awid),
		.m_axi_awaddr      (ddr_axi_awaddr),
		.m_axi_awlen       (ddr_axi_awlen),
		.m_axi_awsize      (ddr_axi_awsize),
		.m_axi_awburst     (ddr_axi_awburst),
		.m_axi_awcache     (ddr_axi_awcache),
		.m_axi_awprot      (ddr_axi_awprot),
		.m_axi_awvalid     (ddr_axi_awvalid),
		.m_axi_awready     (ddr_axi_awready),
		.m_axi_wdata       (ddr_axi_wdata),
		.m_axi_wstrb       (ddr_axi_wstrb),
		.m_axi_wlast       (ddr_axi_wlast),
		.m_axi_wvalid      (ddr_axi_wvalid),
		.m_axi_wready      (ddr_axi_wready),
		.m_axi_bid         (ddr_axi_bid),
		.m_axi_bresp       (ddr_axi_bresp),
		.m_axi_bvalid      (ddr_axi_bvalid),
		.m_axi_bready      (ddr_axi_bready),
		.m_axi_arid        (ddr_axi_arid),
		.m_axi_araddr      (ddr_axi_araddr),
		.m_axi_arlen       (ddr_axi_arlen),
		.m_axi_arsize      (ddr_axi_arsize),
		.m_axi_arburst     (ddr_axi_arburst),
		.m_axi_arcache     (ddr_axi_arcache),
		.m_axi_arprot      (ddr_axi_arprot),
		.m_axi_arvalid     (ddr_axi_arvalid),
		.m_axi_arready     (ddr_axi_arready),
		.m_axi_rid         (ddr_axi_rid),
		.m_axi_rdata       (ddr_axi_rdata),
		.m_axi_rresp       (ddr_axi_rresp),
		.m_axi_rlast       (ddr_axi_rlast),
		.m_axi_rvalid      (ddr_axi_rvalid),
		.m_axi_rready      (ddr_axi_rready),

		// Slave interface disabled (ENABLE_SLAVE = 0)
		.s_axi_awid        (4'd0),
		.s_axi_awaddr      (32'd0),
		.s_axi_awlen       (8'd0),
		.s_axi_awsize      (3'd0),
		.s_axi_awburst     (2'd0),
		.s_axi_awcache     (4'd0),
		.s_axi_awprot      (3'd0),
		.s_axi_awvalid     (1'b0),
		.s_axi_awready     (),
		.s_axi_wdata       (64'd0),
		.s_axi_wstrb       (8'd0),
		.s_axi_wlast       (1'b0),
		.s_axi_wvalid      (1'b0),
		.s_axi_wready      (),
		.s_axi_bid         (),
		.s_axi_bresp       (),
		.s_axi_bvalid      (),
		.s_axi_bready      (1'b0),
		.s_axi_arid        (4'd0),
		.s_axi_araddr      (32'd0),
		.s_axi_arlen       (8'd0),
		.s_axi_arsize      (3'd0),
		.s_axi_arburst     (2'd0),
		.s_axi_arcache     (4'd0),
		.s_axi_arprot      (3'd0),
		.s_axi_arvalid     (1'b0),
		.s_axi_arready     (),
		.s_axi_rid         (),
		.s_axi_rdata       (),
		.s_axi_rresp       (),
		.s_axi_rlast       (),
		.s_axi_rvalid      (),
		.s_axi_rready      (1'b0)
	);

endmodule
