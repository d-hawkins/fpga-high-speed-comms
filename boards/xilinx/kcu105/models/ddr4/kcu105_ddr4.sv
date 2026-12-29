// ----------------------------------------------------------------------------
// kcu105_ddr4.sv
//
// 12/28/2026 D. W. Hawkins (dwh@caltech.edu)
//
// KCU105 Micron DDR4 model.
//
// This module implements the functionality of the KCU105 DDR4 components,
// i.e., 4 x 16-bit 4Gbit devices to create a 64-bit 2GByte DDR4 memory.
//
// The Micron DDR4 model uses a SystemVerilog interface. This component
// hides that detail from the testbench.
//
// ----------------------------------------------------------------------------

module kcu105_ddr4 (
		// Reset
		input         ddr4_reset_n,

		// Clock
		input         ddr4_ck_t,
		input         ddr4_ck_c,

		// Controls
		input         ddr4_cke,
		input         ddr4_act_n,
		input         ddr4_odt,
		input         ddr4_cs_n,

		// Bank and address
		input         ddr4_bg,
		input   [1:0] ddr4_ba,
		input  [16:0] ddr4_adr,

		// Data bus
		inout   [7:0] ddr4_dm_n,
		inout   [7:0] ddr4_dqs_t,
		inout   [7:0] ddr4_dqs_c,
		inout  [63:0] ddr4_dq

	);

	// ------------------------------------------------------------------------
	// Packages
	// ------------------------------------------------------------------------
	//
	import arch_package::*;

	// ------------------------------------------------------------------------
	// Local parameters
	// ------------------------------------------------------------------------
	//
	// 2GByte 64-bit wide DDR4
	localparam ADDR_WIDTH                       = 17;
	localparam DQ_WIDTH                         = 64;
	localparam DQS_WIDTH                        = 8;
	localparam DM_WIDTH                         = 8;
	localparam DRAM_WIDTH                       = 16;
	localparam tCK                              = 833;
	localparam real SYSCLK_PERIOD               = tCK;
	localparam NUM_PHYSICAL_PARTS               = (DQ_WIDTH/DRAM_WIDTH);
	localparam UTYPE_density CONFIGURED_DENSITY = _4G;

	// ------------------------------------------------------------------------
	// DDR Model Enable
	// ------------------------------------------------------------------------
	//
	logic enable = 1;
	wire model_enable;
	assign model_enable = enable;

	// ------------------------------------------------------------------------
	// DDR Model Instances
	// ------------------------------------------------------------------------
	//
	// Interface instances
	//  - 4 x 16-bit devices
	DDR4_if #(
		.CONFIGURED_DQ_BITS (DRAM_WIDTH)
	) iDDR4[0:NUM_PHYSICAL_PARTS-1]();

	// Model Instances
	for (genvar i = 0; i < NUM_PHYSICAL_PARTS; i++) begin: g1
		ddr4_model  #(
			.CONFIGURED_DQ_BITS (DRAM_WIDTH),
			.CONFIGURED_DENSITY (CONFIGURED_DENSITY)
		) ddr4 (
			.model_enable (model_enable),
			.iDDR4        (iDDR4[i]    )
		);
	end

	// ------------------------------------------------------------------------
	// XSIM work-around for lack of alias support
	// ------------------------------------------------------------------------
	//
`ifdef XILINX_SIMULATOR
	// Track JEDEC DDR4 READ commands ({CS_n, ACT_n, RAS_n, CAS_n, WE_n} == 5'b0_1_1_0_1)
	// so bidirectional DQ/DQS switch cleanly without feedback loops in XSIM.
	logic [5:0] rd_window = 6'd0;
	wire        is_read_dir = (rd_window != 6'd0);

	always_ff @(posedge ddr4_ck_t) begin
		if (!ddr4_reset_n) begin
			rd_window <= 6'd0;
		end else if (!ddr4_cs_n && ddr4_act_n && (ddr4_adr[16:14] == 3'b101)) begin
			rd_window <= 6'd28; // Covers RL + BL8 read burst
		end else if (!ddr4_cs_n && ddr4_act_n && (ddr4_adr[16:14] == 3'b100)) begin
			rd_window <= 6'd0;  // Write command -> FPGA drives bus
		end else if (rd_window != 6'd0) begin
			rd_window <= rd_window - 6'd1;
		end
	end
`endif

	// ------------------------------------------------------------------------
	// Interface to Port connections
	// ------------------------------------------------------------------------
	//
	// See the Micron interface.sv file for the list of interface signals.
	//
	for (genvar i = 0; i < NUM_PHYSICAL_PARTS; i++) begin: g2
		// Common connections
		assign iDDR4[i].RESET_n   = ddr4_reset_n;
		assign iDDR4[i].CK[1]     = ddr4_ck_t;
		assign iDDR4[i].CK[0]     = ddr4_ck_c;
		assign iDDR4[i].CKE       = ddr4_cke;
		assign iDDR4[i].ACT_n     = ddr4_act_n;
		assign iDDR4[i].ODT       = ddr4_odt;
		assign iDDR4[i].CS_n      = ddr4_cs_n;
		assign iDDR4[i].RAS_n_A16 = ddr4_adr[16];
		assign iDDR4[i].CAS_n_A15 = ddr4_adr[15];
		assign iDDR4[i].WE_n_A14  = ddr4_adr[14];
		assign iDDR4[i].ADDR      = ddr4_adr[13:0];
		assign iDDR4[i].BG        = ddr4_bg;
		assign iDDR4[i].BA        = ddr4_ba;

		// Per device bidirectional connections
`ifdef XILINX_SIMULATOR
		// XSIM work-around
		assign iDDR4[i].DM_n          = ddr4_dm_n[2*i +: 2];
		assign iDDR4[i].DQS_t         = is_read_dir ? 2'bzz    : ddr4_dqs_t[ 2*i +:  2];
		assign iDDR4[i].DQS_c         = is_read_dir ? 2'bzz    : ddr4_dqs_c[ 2*i +:  2];
		assign iDDR4[i].DQ            = is_read_dir ? 16'hzzzz : ddr4_dq   [16*i +: 16];
		assign ddr4_dqs_t[ 2*i +:  2] = is_read_dir ? iDDR4[i].DQS_t : 2'bzz;
		assign ddr4_dqs_c[ 2*i +:  2] = is_read_dir ? iDDR4[i].DQS_c : 2'bzz;
		assign ddr4_dq   [16*i +: 16] = is_read_dir ? iDDR4[i].DQ    : 16'hzzzz;
`else
		// XSIM does not support alias
		alias iDDR4[i].DM_n          = ddr4_dm_n [ 2*i +:  2];
		alias iDDR4[i].DQS_t         = ddr4_dqs_t[ 2*i +:  2];
		alias iDDR4[i].DQS_c         = ddr4_dqs_c[ 2*i +:  2];
		alias iDDR4[i].DQ            = ddr4_dq   [16*i +: 16];
`endif

		// Unused interface signals
		assign iDDR4[i].C         = 0;
		assign iDDR4[i].ADDR_17   = 0;
//		assign iDDR4[i].ALERT_n   = 1;
		assign iDDR4[i].PARITY    = 0;
		assign iDDR4[i].TEN       = 0;
		assign iDDR4[i].ZQ        = 0;
		assign iDDR4[i].PWR       = 1;
		assign iDDR4[i].VREF_CA   = 1;
		assign iDDR4[i].VREF_DQ   = 1;
	end
endmodule

// XSIM work-around
module kcu105_ddr4_bidir #(
	parameter int WIDTH = 16
) (
	inout wire [WIDTH-1:0] a,
	inout wire [WIDTH-1:0] b
);
	alias a = b;
endmodule
