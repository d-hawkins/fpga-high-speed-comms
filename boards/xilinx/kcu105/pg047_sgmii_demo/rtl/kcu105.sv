// ----------------------------------------------------------------------------
// kcu105.sv
//
// 12/23/2026 D. W. Hawkins (dwh@caltech.edu)
//
// Xilinx Kintex UltraScale KCU105 top-level design.
//
// ----------------------------------------------------------------------------
// References
// ----------
//
// [1] Xilinx, "UG974: UltraScale Architecture Libraries Guide",
//     (v2019.2) October 30, 2019.
//
// ----------------------------------------------------------------------------

module kcu105 #(
		// SGMII PHY Address
		parameter bit SGMII_PHY_ADDR = 1'b1,

		// AXIS-to-SGMII Bridge parameters
		parameter bit ENABLE_AN      = 1'b1,
		parameter int MAX_FRAG_BYTES = 1496,
		parameter int FIFO_DEPTH     = 32768,
		parameter int SIM_MODE       = 0      // 0 for synthesis
	) (

		// --------------------------------------------------------------------
		// Reset
		// --------------------------------------------------------------------
		//
		input        cpu_reset,

		// --------------------------------------------------------------------
		// Clock
		// --------------------------------------------------------------------
		//
		input        clk_125mhz_p,
		input        clk_125mhz_n,

		// --------------------------------------------------------------------
		// Ethernet PHY
		// --------------------------------------------------------------------
		//
		// LVDS reference clock
		input       eth_phy_sgmii_clk_p,
		input       eth_phy_sgmii_clk_n,

		// LVDS SGMII
		input       eth_phy_sgmii_rx_p,
		input       eth_phy_sgmii_rx_n,
		output      eth_phy_sgmii_tx_p,
		output      eth_phy_sgmii_tx_n,

		// MDIO interface
		output       eth_phy_rst_n,
		input        eth_phy_int_n,
		output       eth_phy_mdc,
		inout        eth_phy_mdio,

		// --------------------------------------------------------------------
		// User I/O
		// --------------------------------------------------------------------
		//
		// Push buttons
		input  [4:0] pb,
		//
		// DIP switches
		input  [3:0] sw,
		//
		// LEDs
		output [7:0] led,
		//
		// UART
		input        uart_rx,
		output       uart_tx
	);

	// ------------------------------------------------------------------------
	// Local parameters
	// ------------------------------------------------------------------------
	//
	// Clock frequencies
	localparam real CLK_125MHZ_FREQUENCY = 125.0e6;

	// LED blink rate
	localparam real BLINK_PERIOD = 0.5;

	// Counter width
	//
	// Note: the integer'() casts are important, without them Vivado
	// generates incorrect counter widths (much wider than expected)
	//
	// 8 LEDs driven by 125MHz
	localparam integer WIDTH =
	  $clog2(integer'(CLK_125MHZ_FREQUENCY*BLINK_PERIOD))+7;

	// ------------------------------------------------------------------------
	// Local signals
	// ------------------------------------------------------------------------
	//
	// Differential clock buffer outputs
	wire clk_in;
	wire clk;
	wire reset_n;

	// Counter
	logic [WIDTH-1:0] count;

	// Control and status
	wire  [31:0] control;
	logic [31:0] status;

	// Ethernet clock and reset
	wire eth_clk;
	wire eth_reset_n;

	// Ethernet status
	wire [15:0] eth_status_vector;
	wire        eth_an_interrupt;

	// MDIO Controller
	wire mdc;
	wire mdio_i;
	wire mdio_o;
	wire mdio_t;

	// Ethernet PHY (IOBUF) MDIO tri-state
	wire eth_phy_mdio_i;
	wire eth_phy_mdio_o;
	wire eth_phy_mdio_t;

	// SGMII PHY MDIO
	wire sgmii_phy_mdc;
	wire sgmii_phy_mdio_i;
	wire sgmii_phy_mdio_o;
	wire sgmii_phy_mdio_t;

	// AXI4-Lite MDIO Controller
    wire        s0_axil_awready;
    wire        s0_axil_awvalid;
    wire  [2:0] s0_axil_awprot;
    wire  [4:0] s0_axil_awaddr;
    wire        s0_axil_wready;
    wire        s0_axil_wvalid;
    wire  [3:0] s0_axil_wstrb;
    wire [31:0] s0_axil_wdata;
    wire        s0_axil_bready;
    wire        s0_axil_bvalid;
    wire  [1:0] s0_axil_bresp;
    wire        s0_axil_arready;
    wire        s0_axil_arvalid;
    wire  [2:0] s0_axil_arprot;
    wire  [4:0] s0_axil_araddr;
    wire        s0_axil_rready;
    wire        s0_axil_rvalid;
    wire [31:0] s0_axil_rdata;
    wire  [1:0] s0_axil_rresp;

	// AXI4-Lite AXIS SGMII Controller
	wire        s1_axil_awready;
	wire        s1_axil_awvalid;
    wire  [2:0] s1_axil_awprot;
	wire  [7:0] s1_axil_awaddr;
	wire        s1_axil_wready;
	wire        s1_axil_wvalid;
	wire  [3:0] s1_axil_wstrb;
	wire [31:0] s1_axil_wdata;
	wire        s1_axil_bready;
	wire        s1_axil_bvalid;
	wire  [1:0] s1_axil_bresp;
	wire        s1_axil_arready;
	wire        s1_axil_arvalid;
    wire  [2:0] s1_axil_arprot;
	wire  [7:0] s1_axil_araddr;
	wire        s1_axil_rready;
	wire        s1_axil_rvalid;
	wire [31:0] s1_axil_rdata;
	wire  [1:0] s1_axil_rresp;

	// AXI4-Stream loopback
	wire [7:0]  axis_tdata;
	wire        axis_tvalid;
	wire        axis_tready;
	wire        axis_tlast;
	wire        axis_tuser;

	// ------------------------------------------------------------------------
	// Differential clock receivers
	// ------------------------------------------------------------------------
	//
	// 125MHz differential input
	IBUFDS u1 (
		.I  (clk_125mhz_p),
		.IB (clk_125mhz_n),
		.O  (clk_in)
	);

	// 125MHz global clock buffer
	BUFG u2 (
		.I(clk_in),
		.O(clk)
	);

	// ------------------------------------------------------------------------
	// Reset synchronizer
	// ------------------------------------------------------------------------
	//
	// See XPM_CDC_ASYNC_RESET in [1] for details. The source code is:
	// C:\software\Xilinx\Vivado\2019.2\data\ip\xpm\xpm_cdc\hdl\xpm_cdc.sv
	//
	xpm_cdc_async_rst #(
		.DEST_SYNC_FF    (2), // Number of synchronization registers
		.INIT_SYNC_FF    (0), // Synchronizer initial values
		.RST_ACTIVE_HIGH (0)  // Active low reset
	) u3 (

		// Async reset input
		.src_arst (~cpu_reset),

		// Async assert, synchronous deassert reset output
		.dest_clk (clk       ),
		.dest_arst(reset_n   )
	);

	// ------------------------------------------------------------------------
	// Counter
	// ------------------------------------------------------------------------
	//
	always_ff @(negedge reset_n or posedge clk) begin
		if (~reset_n) begin
			count <= '0;
		end
		else begin
			count <= count + 1;
		end
	end

	// ------------------------------------------------------------------------
	// UART loopback
	// ------------------------------------------------------------------------
	//
	assign uart_tx = uart_rx;

	// ------------------------------------------------------------------------
	// Block Design
	// ------------------------------------------------------------------------
	//
	system u4 (
		// AXI4 Reset and Clock for on-board 125MHz oscillator
		.reset_n        (reset_n        ),
		.clk            (clk            ),
		.control        (control        ),
		.status         (status         ),

		// AXI4-Lite Master interface to MDIO Controller
		.m0_axi_awready (s0_axil_awready),
		.m0_axi_awvalid (s0_axil_awvalid),
		.m0_axi_awprot  (s0_axil_awprot ),
		.m0_axi_awaddr  (s0_axil_awaddr ),
		.m0_axi_wready  (s0_axil_wready ),
		.m0_axi_wvalid  (s0_axil_wvalid ),
		.m0_axi_wstrb   (s0_axil_wstrb  ),
		.m0_axi_wdata   (s0_axil_wdata  ),
		.m0_axi_bready  (s0_axil_bready ),
		.m0_axi_bvalid  (s0_axil_bvalid ),
		.m0_axi_bresp   (s0_axil_bresp  ),
		.m0_axi_arready (s0_axil_arready),
		.m0_axi_arvalid (s0_axil_arvalid),
		.m0_axi_arprot  (s0_axil_arprot ),
		.m0_axi_araddr  (s0_axil_araddr ),
		.m0_axi_rready  (s0_axil_rready ),
		.m0_axi_rvalid  (s0_axil_rvalid ),
		.m0_axi_rdata   (s0_axil_rdata  ),
		.m0_axi_rresp   (s0_axil_rresp  ),

		// AXI4-Lite Master interface to SGMII Controller
		.m1_axi_reset_n (eth_reset_n    ),
		.m1_axi_clk     (eth_clk        ),
		.m1_axi_awready (s1_axil_awready),
		.m1_axi_awvalid (s1_axil_awvalid),
		.m1_axi_awprot  (s1_axil_awprot ),
		.m1_axi_awaddr  (s1_axil_awaddr ),
		.m1_axi_wready  (s1_axil_wready ),
		.m1_axi_wvalid  (s1_axil_wvalid ),
		.m1_axi_wstrb   (s1_axil_wstrb  ),
		.m1_axi_wdata   (s1_axil_wdata  ),
		.m1_axi_bready  (s1_axil_bready ),
		.m1_axi_bvalid  (s1_axil_bvalid ),
		.m1_axi_bresp   (s1_axil_bresp  ),
		.m1_axi_arready (s1_axil_arready),
		.m1_axi_arvalid (s1_axil_arvalid),
		.m1_axi_arprot  (s1_axil_arprot ),
		.m1_axi_araddr  (s1_axil_araddr ),
		.m1_axi_rready  (s1_axil_rready ),
		.m1_axi_rvalid  (s1_axil_rvalid ),
		.m1_axi_rdata   (s1_axil_rdata  ),
		.m1_axi_rresp   (s1_axil_rresp  )
	);

	// Status readback
	//
	// [31:29]  3'h0
	// [28:24]  pb[4:0]
	// [23:20]  sw[3:0]
	// [19:17]  3'h0
	//    [16]  eth_reset_n
	// [15:00]  control[15:00]
	//
	assign status = {
		3'h0,
		pb,
		sw,
		3'h0,
		eth_reset_n,
		control[15:0]
	};

	// ------------------------------------------------------------------------
	// LED outputs
	// ------------------------------------------------------------------------
	//
	// Multiplexed LED drivers
	assign led = control[8] ? control[7:0] : count[WIDTH-1 -: 8];

	// ------------------------------------------------------------------------
	// AXI4-Lite MDIO Master
	// ------------------------------------------------------------------------
	//
	axil_mdio_master #(
		.AXI_ADDR_WIDTH ( 5),
		.AXI_DATA_WIDTH (32)
	) u5 (
		.s_axi_areset_n (reset_n        ),
		.s_axi_aclk     (clk            ),
		.s_axi_awaddr   (s0_axil_awaddr ),
		.s_axi_awprot   (s0_axil_awprot ),
		.s_axi_awvalid  (s0_axil_awvalid),
		.s_axi_awready  (s0_axil_awready),
		.s_axi_wdata    (s0_axil_wdata  ),
		.s_axi_wstrb    (s0_axil_wstrb  ),
		.s_axi_wvalid   (s0_axil_wvalid ),
		.s_axi_wready   (s0_axil_wready ),
		.s_axi_bresp    (s0_axil_bresp  ),
		.s_axi_bvalid   (s0_axil_bvalid ),
		.s_axi_bready   (s0_axil_bready ),
		.s_axi_araddr   (s0_axil_araddr ),
		.s_axi_arprot   (s0_axil_arprot ),
		.s_axi_arvalid  (s0_axil_arvalid),
		.s_axi_arready  (s0_axil_arready),
		.s_axi_rdata    (s0_axil_rdata  ),
		.s_axi_rresp    (s0_axil_rresp  ),
		.s_axi_rvalid   (s0_axil_rvalid ),
		.s_axi_rready   (s0_axil_rready ),
		.mdc            (mdc            ),
		.mdio_i         (mdio_i         ),
		.mdio_o         (mdio_o         ),
		.mdio_t         (mdio_t         ),
		.phy_rst_n      (eth_phy_rst_n  ),
		.phy_int_n      (eth_phy_int_n  ),
		.irq            ( )
	);

	// ------------------------------------------------------------------------
	// MDIO Master to Slave Connections
	// ------------------------------------------------------------------------
	//
	// Ethernet PHY MDIO
	assign eth_phy_mdc    = mdc;
	assign eth_phy_mdio_i = mdio_o;
	assign eth_phy_mdio_t = mdio_t;

	// Ethernet PHY MDIO tri-state buffer
	IOBUF u6 (
		.O  (eth_phy_mdio_o), // Buffer output, input from MDIO bus
		.I  (eth_phy_mdio_i), // Buffer input, output to MDIO bus
		.T  (eth_phy_mdio_t), // Buffer input, output tri-state
		.IO (eth_phy_mdio  )
	);

	// SGMII PCS/PMA MDIO (only present when Auto-Negotiation is enabled)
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

	// ------------------------------------------------------------------------
	// AXIS-to-SGMII Bridge
	// ------------------------------------------------------------------------
	//
	axis_sgmii_bridge #(
		.ENABLE_AN      (ENABLE_AN     ),
		.MAX_FRAG_BYTES (MAX_FRAG_BYTES),
		.FIFO_DEPTH     (FIFO_DEPTH    ),
		.SIM_MODE       (SIM_MODE      )
	) u7 (
		// 625 MHz LVDS Reference Clock & Async Reset
		.refclk625_p    (eth_phy_sgmii_clk_p),
		.refclk625_n    (eth_phy_sgmii_clk_n),
		.reset          (cpu_reset          ),
		.signal_detect  (1'b1               ),

 		// Exported 125 MHz Fabric Clock & Synchronous Active-Low Reset
		.clk125_out     (eth_clk            ),
		.rst125_n_out   (eth_reset_n        ),
		.status_vector  (eth_status_vector  ),
		.an_interrupt   (eth_an_interrupt   ),

		// Serial SGMII LVDS Differential Pairs
		.txp            (eth_phy_sgmii_tx_p ),
		.txn            (eth_phy_sgmii_tx_n ),
		.rxp            (eth_phy_sgmii_rx_p ),
		.rxn            (eth_phy_sgmii_rx_n ),

		// MDIO Management Interface (used when ENABLE_AN == 1)
		.mdc            (sgmii_phy_mdc      ),
		.mdio_i         (sgmii_phy_mdio_i   ),
		.mdio_o         (sgmii_phy_mdio_o   ),
		.mdio_t         (sgmii_phy_mdio_t   ),
		.phyaddr        (5'(SGMII_PHY_ADDR) ),

		// AXI4-Lite Control & DFT Statistics Register Interface
		.s_axil_awaddr  (s1_axil_awaddr     ),
		.s_axil_awvalid (s1_axil_awvalid    ),
		.s_axil_awready (s1_axil_awready    ),
		.s_axil_wdata   (s1_axil_wdata      ),
		.s_axil_wstrb   (s1_axil_wstrb      ),
		.s_axil_wvalid  (s1_axil_wvalid     ),
		.s_axil_wready  (s1_axil_wready     ),
		.s_axil_bresp   (s1_axil_bresp      ),
		.s_axil_bvalid  (s1_axil_bvalid     ),
		.s_axil_bready  (s1_axil_bready     ),
		.s_axil_araddr  (s1_axil_araddr     ),
		.s_axil_arvalid (s1_axil_arvalid    ),
		.s_axil_arready (s1_axil_arready    ),
		.s_axil_rdata   (s1_axil_rdata      ),
		.s_axil_rresp   (s1_axil_rresp      ),
		.s_axil_rvalid  (s1_axil_rvalid     ),
		.s_axil_rready  (s1_axil_rready     ),

		// Client AXI4-Stream Slave (TX into SGMII)
		.s_axis_tdata   (axis_tdata         ),
		.s_axis_tvalid  (axis_tvalid        ),
		.s_axis_tready  (axis_tready        ),
		.s_axis_tlast   (axis_tlast         ),
		.s_axis_tuser   (axis_tuser         ),

		// Client AXI4-Stream Master (RX from SGMII)
		.m_axis_tdata   (axis_tdata         ),
		.m_axis_tvalid  (axis_tvalid        ),
		.m_axis_tready  (axis_tready        ),
		.m_axis_tlast   (axis_tlast         ),
		.m_axis_tuser   (axis_tuser         )
	);

endmodule

