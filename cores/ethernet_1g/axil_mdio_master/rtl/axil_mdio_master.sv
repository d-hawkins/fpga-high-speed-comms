// ----------------------------------------------------------------------------
// axil_mdio_master.sv
//
// 12/17/2026 D. W. Hawkins (dwh@caltech.edu)
//
// AXI4-Lite MDIO Master Interface.
//
// This code was developed for the KCU105 to interface to the Marvell PHY.
// This component controls the Marvell PHY reset and interrupt pin.
//
// ----------------------------------------------------------------------------

module axil_mdio_master #(
    parameter int AXI_ADDR_WIDTH = 5,
    parameter int AXI_DATA_WIDTH = 32
) (
    // AXI4-Lite Slave Interface
    input  logic                        s_axi_aclk,
    input  logic                        s_axi_areset_n,

    input  logic [AXI_ADDR_WIDTH-1:0]   s_axi_awaddr,
    input  logic [2:0]                  s_axi_awprot,
    input  logic                        s_axi_awvalid,
    output logic                        s_axi_awready,

    input  logic [AXI_DATA_WIDTH-1:0]   s_axi_wdata,
    input  logic [AXI_DATA_WIDTH/8-1:0] s_axi_wstrb,
    input  logic                        s_axi_wvalid,
    output logic                        s_axi_wready,

    output logic [1:0]                  s_axi_bresp,
    output logic                        s_axi_bvalid,
    input  logic                        s_axi_bready,

    input  logic [AXI_ADDR_WIDTH-1:0]   s_axi_araddr,
    input  logic [2:0]                  s_axi_arprot,
    input  logic                        s_axi_arvalid,
    output logic                        s_axi_arready,

    output logic [AXI_DATA_WIDTH-1:0]   s_axi_rdata,
    output logic [1:0]                  s_axi_rresp,
    output logic                        s_axi_rvalid,
    input  logic                        s_axi_rready,

    // External PHY Pins (KCU105 Marvell M88E1111)
    output logic                        mdc,
    input  logic                        mdio_i,
    output logic                        mdio_o,
    output logic                        mdio_t,
    output logic                        phy_rst_n,
    input  logic                        phy_int_n,

    // Interrupt Output to Processor / INTC
    output logic                        irq
);

    // -------------------------------------------------------------------------
    // Register Offsets
    // -------------------------------------------------------------------------
    localparam logic [4:0] ADDR_CTRL_CONFIG   = 5'h00;
    localparam logic [4:0] ADDR_ADDR_OP       = 5'h04;
    localparam logic [4:0] ADDR_WR_DATA       = 5'h08;
    localparam logic [4:0] ADDR_RD_STATUS     = 5'h0C;
    localparam logic [4:0] ADDR_PHY_CTRL_STAT = 5'h10;

    // -------------------------------------------------------------------------
    // Registers & Internal Signals
    // -------------------------------------------------------------------------
    // 0x00: CTRL_CONFIG
    logic        reg_en;
    logic        reg_c45_mode;
    logic        reg_pre_sup;
    logic [15:0] reg_clk_div;

    // 0x04: ADDR_OP
    logic [1:0]  reg_op;
    logic [4:0]  reg_phy_addr;
    logic [4:0]  reg_reg_addr;
    logic        start_txn;

    // 0x08: WR_DATA
    logic [15:0] reg_wr_data;

    // 0x0C: RD_STATUS
    logic        stat_busy;
    logic        stat_done;
    logic        stat_no_ack;
    logic [15:0] stat_rd_data;

    // 0x10: PHY_CTRL_STAT
    logic        reg_phy_rst_n;
    logic        reg_phy_int_en;
    logic        reg_mdio_irq_en;
    logic        phy_int_sticky;

    // Synchronizers for external interrupt input
    logic [1:0]  phy_int_n_sync;
    logic        phy_int_active;
    logic        phy_int_active_d;

    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            phy_int_n_sync   <= 2'b11;
            phy_int_active_d <= 1'b0;
        end else begin
            phy_int_n_sync   <= {phy_int_n_sync[0], phy_int_n};
            phy_int_active_d <= phy_int_active;
        end
    end

    assign phy_int_active = ~phy_int_n_sync[1];
    assign phy_rst_n      = reg_phy_rst_n;
    assign irq            = (reg_phy_int_en && (phy_int_active || phy_int_sticky)) ||
                            (reg_mdio_irq_en && stat_done);

    // -------------------------------------------------------------------------
    // AXI4-Lite Slave Interface Logic
    // -------------------------------------------------------------------------
    logic aw_en;
    logic [AXI_ADDR_WIDTH-1:0] axi_awaddr_lat;
    logic [AXI_ADDR_WIDTH-1:0] axi_araddr_lat;

    assign s_axi_bresp = 2'b00; // OKAY
    assign s_axi_rresp = 2'b00; // OKAY

    // Write Address & Write Data Handshake
    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            s_axi_awready  <= 1'b0;
            s_axi_wready   <= 1'b0;
            aw_en          <= 1'b1;
            axi_awaddr_lat <= '0;
        end else begin
            if (~s_axi_awready && s_axi_awvalid && s_axi_wvalid && aw_en) begin
                s_axi_awready  <= 1'b1;
                s_axi_wready   <= 1'b1;
                aw_en          <= 1'b0;
                axi_awaddr_lat <= s_axi_awaddr;
            end else begin
                s_axi_awready <= 1'b0;
                s_axi_wready  <= 1'b0;
                if (s_axi_bvalid && s_axi_bready) begin
                    aw_en <= 1'b1;
                end
            end
        end
    end

    // Write Response Channel
    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            s_axi_bvalid <= 1'b0;
        end else begin
            if (s_axi_awready && s_axi_awvalid && s_axi_wready && s_axi_wvalid && ~s_axi_bvalid) begin
                s_axi_bvalid <= 1'b1;
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // Register Write Execution
    wire slv_reg_wren = s_axi_wready && s_axi_wvalid && s_axi_awready && s_axi_awvalid;

    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            reg_en          <= 1'b0;
            reg_c45_mode    <= 1'b0;
            reg_pre_sup     <= 1'b0;
            reg_clk_div     <= 16'd19; // Default 2.5 MHz @ 100 MHz AXI clk
            reg_op          <= 2'b00;
            reg_phy_addr    <= 5'd0;
            reg_reg_addr    <= 5'd0;
            reg_wr_data     <= 16'd0;
            reg_phy_rst_n   <= 1'b0;   // Hold PHY in reset out of FPGA config
            reg_phy_int_en  <= 1'b0;
            reg_mdio_irq_en <= 1'b0;
            phy_int_sticky  <= 1'b0;
            start_txn       <= 1'b0;
        end else begin
            start_txn <= 1'b0;

            // Latch rising edge of active PHY interrupt
            if (phy_int_active && !phy_int_active_d) begin
                phy_int_sticky <= 1'b1;
            end

            if (slv_reg_wren) begin
                case (axi_awaddr_lat[4:0])
                    ADDR_CTRL_CONFIG: begin
                        if (s_axi_wstrb[3]) begin
                            reg_en       <= s_axi_wdata[31];
                            reg_c45_mode <= s_axi_wdata[30];
                            reg_pre_sup  <= s_axi_wdata[29];
                        end
                        if (s_axi_wstrb[1]) reg_clk_div[15:8] <= s_axi_wdata[15:8];
                        if (s_axi_wstrb[0]) reg_clk_div[7:0]  <= s_axi_wdata[7:0];
                    end

                    ADDR_ADDR_OP: begin
                        if (s_axi_wstrb[2]) reg_op       <= s_axi_wdata[17:16];
                        if (s_axi_wstrb[1]) reg_phy_addr <= s_axi_wdata[12:8];
                        if (s_axi_wstrb[0]) reg_reg_addr <= s_axi_wdata[4:0];
                        if (reg_en && !stat_busy) begin
                            start_txn <= 1'b1;
                        end
                    end

                    ADDR_WR_DATA: begin
                        if (s_axi_wstrb[1]) reg_wr_data[15:8] <= s_axi_wdata[15:8];
                        if (s_axi_wstrb[0]) reg_wr_data[7:0]  <= s_axi_wdata[7:0];
                    end

                    ADDR_PHY_CTRL_STAT: begin
                        if (s_axi_wstrb[3]) begin
                            reg_phy_rst_n   <= s_axi_wdata[31];
                            reg_phy_int_en  <= s_axi_wdata[30];
                            reg_mdio_irq_en <= s_axi_wdata[29];
                        end
                        // W1C for sticky interrupt
                        if (s_axi_wstrb[0] && s_axi_wdata[0]) begin
                            phy_int_sticky <= 1'b0;
                        end
                    end

                    default: ;
                endcase
            end
        end
    end

    // Read Address & Read Data Channel
    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            s_axi_arready  <= 1'b0;
            s_axi_rvalid   <= 1'b0;
            axi_araddr_lat <= '0;
            s_axi_rdata    <= '0;
        end else begin
            if (~s_axi_arready && s_axi_arvalid) begin
                s_axi_arready  <= 1'b1;
                axi_araddr_lat <= s_axi_araddr;
            end else begin
                s_axi_arready <= 1'b0;
            end

            if (s_axi_arready && s_axi_arvalid && ~s_axi_rvalid) begin
                s_axi_rvalid <= 1'b1;
                case (axi_araddr_lat[4:0])
                    ADDR_CTRL_CONFIG:   s_axi_rdata <= {reg_en, reg_c45_mode, reg_pre_sup, 13'd0, reg_clk_div};
                    ADDR_ADDR_OP:       s_axi_rdata <= {14'd0, reg_op, 3'd0, reg_phy_addr, 3'd0, reg_reg_addr};
                    ADDR_WR_DATA:       s_axi_rdata <= {16'd0, reg_wr_data};
                    ADDR_RD_STATUS:     s_axi_rdata <= {stat_busy, stat_done, stat_no_ack, 13'd0, stat_rd_data};
                    ADDR_PHY_CTRL_STAT: s_axi_rdata <= {reg_phy_rst_n, reg_phy_int_en, reg_mdio_irq_en, 27'd0, phy_int_active, phy_int_sticky};
                    default:            s_axi_rdata <= 32'h0000_0000;
                endcase
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------------------------
    // MDIO Frame Shift Engine (IEEE 802.3 Clause 22 & Clause 45)
    // -------------------------------------------------------------------------
    typedef enum logic [2:0] {
        ST_IDLE,
        ST_PREAMBLE,
        ST_HEADER,
        ST_TA,
        ST_DATA,
        ST_DONE
    } mdio_state_t;

    mdio_state_t state;

    logic [15:0] clk_cnt;
    logic        mdc_reg;
    logic        mdc_rise;
    logic        mdc_fall;

    logic [5:0]  bit_cnt;
    logic [13:0] shift_out;
    logic [15:0] data_shift;
    logic        mdio_out_en;
    logic        mdio_out_val;
    logic        is_read_op;

    // Outputs
    assign mdio_t = !mdio_out_en;
    assign mdio_o = mdio_out_val;
    assign mdc    = mdc_reg;

    // Determine if current operation expects data from PHY
    // Clause 22: OP == 2'b10 is Read
    // Clause 45: OP[1] == 1'b1 (2'b11 Read, 2'b10 Post-Read-Inc) is Read
    assign is_read_op = reg_c45_mode ? reg_op[1] : (reg_op == 2'b10);

    // MDC Clock Divider (runs only when active)
    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            clk_cnt  <= 16'd0;
            mdc_reg  <= 1'b0;
            mdc_rise <= 1'b0;
            mdc_fall <= 1'b0;
        end else begin
			if (!reg_en || state == ST_IDLE) begin
				clk_cnt  <= 16'd0;
				mdc_reg  <= 1'b0;
				mdc_rise <= 1'b0;
				mdc_fall <= 1'b0;
	        end else begin
				mdc_rise <= 1'b0;
				mdc_fall <= 1'b0;
				if (clk_cnt >= reg_clk_div) begin
					clk_cnt <= 16'd0;
					mdc_reg <= ~mdc_reg;
					if (~mdc_reg) mdc_rise <= 1'b1;
					else          mdc_fall <= 1'b1;
				end else begin
					clk_cnt <= clk_cnt + 16'd1;
				end
			end
		end
    end

    // MDIO State Machine
    always_ff @(negedge s_axi_areset_n or posedge s_axi_aclk) begin
        if (!s_axi_areset_n) begin
            state        <= ST_IDLE;
            stat_busy    <= 1'b0;
            stat_done    <= 1'b0;
            stat_no_ack  <= 1'b0;
            stat_rd_data <= 16'd0;
            mdio_out_en  <= 1'b0;
            mdio_out_val <= 1'b1;
            bit_cnt      <= 6'd0;
            shift_out    <= 14'd0;
            data_shift   <= 16'd0;
        end else begin
			if (!reg_en) begin
				state        <= ST_IDLE;
				stat_busy    <= 1'b0;
				stat_done    <= 1'b0;
				stat_no_ack  <= 1'b0;
				stat_rd_data <= 16'd0;
				mdio_out_en  <= 1'b0;
				mdio_out_val <= 1'b1;
				bit_cnt      <= 6'd0;
				shift_out    <= 14'd0;
				data_shift   <= 16'd0;
			end else begin
				case (state)
					ST_IDLE: begin
						mdio_out_en  <= 1'b0;
						mdio_out_val <= 1'b1;
						if (start_txn) begin
							stat_busy   <= 1'b1;
							stat_done   <= 1'b0;
							stat_no_ack <= 1'b0;
							// ST: 01 for C22, 00 for C45
							shift_out   <= {1'b0, ~reg_c45_mode, reg_op, reg_phy_addr, reg_reg_addr};
							data_shift  <= reg_wr_data;
							if (reg_pre_sup) begin
							    state        <= ST_HEADER;
							    bit_cnt      <= 6'd13;
							    mdio_out_en  <= 1'b1;
							    mdio_out_val <= 1'b0; // First ST bit (ST[1]) is always 0
							    shift_out    <= {~reg_c45_mode, reg_op, reg_phy_addr, reg_reg_addr, 1'b0};
							end else begin
								state        <= ST_PREAMBLE;
								bit_cnt      <= 6'd31;
								mdio_out_en  <= 1'b1;
								mdio_out_val <= 1'b1;
							end
						end
					end

					// 32 bits of '1' on MDIO, updated on MDC falling edge
					ST_PREAMBLE: begin
						if (mdc_fall) begin
							if (bit_cnt == 6'd0) begin
								state        <= ST_HEADER;
								bit_cnt      <= 6'd13;
								mdio_out_val <= shift_out[13];
								shift_out    <= {shift_out[12:0], 1'b0};
							end else begin
								bit_cnt <= bit_cnt - 6'd1;
							end
						end
					end

					// 14-bit Header: ST(2) + OP(2) + PHYADR(5) + REGADR(5)
					ST_HEADER: begin
						if (mdc_fall) begin
							if (bit_cnt == 6'd0) begin
								state   <= ST_TA;
								bit_cnt <= 6'd1;
								if (is_read_op) begin
									mdio_out_en <= 1'b0; // Release bus for Read TA
								end else begin
									mdio_out_en  <= 1'b1;
									mdio_out_val <= 1'b1; // Write TA bit 1 = '1'
								end
							end else begin
								bit_cnt      <= bit_cnt - 6'd1;
								mdio_out_val <= shift_out[13];
								shift_out    <= {shift_out[12:0], 1'b0};
							end
						end
					end

					// 2-bit Turnaround (TA)
					// Note: mdc_rise is asserted 1 s_axi_aclk cycle AFTER mdc_reg rises,
					// so mdio is sampled cleanly after the rising edge of mdc.
					ST_TA: begin
						if (mdc_rise && is_read_op && (bit_cnt == 6'd0)) begin
							// On 2nd TA rising edge, PHY must drive MDIO low ('0')
							if (mdio_i !== 1'b0) begin
								stat_no_ack <= 1'b1;
							end
						end

						if (mdc_fall) begin
							if (bit_cnt == 6'd1) begin
								bit_cnt <= 6'd0;
								if (!is_read_op) begin
									mdio_out_val <= 1'b0; // Write TA bit 2 = '0'
								end
							end else begin
								state   <= ST_DATA;
								bit_cnt <= 6'd15;
								if (is_read_op) begin
									mdio_out_en <= 1'b0;
								end else begin
									mdio_out_en  <= 1'b1;
									mdio_out_val <= data_shift[15];
									data_shift   <= {data_shift[14:0], 1'b0};
								end
							end
						end
					end

					// 16-bit Data Payload
					ST_DATA: begin
						if (mdc_rise && is_read_op) begin
							data_shift <= {data_shift[14:0], mdio_i};
						end

						if (mdc_fall) begin
							if (bit_cnt == 6'd0) begin
								state       <= ST_DONE;
								mdio_out_en <= 1'b0;
							end else begin
								bit_cnt <= bit_cnt - 6'd1;
								if (!is_read_op) begin
									mdio_out_val <= data_shift[15];
									data_shift   <= {data_shift[14:0], 1'b0};
								end
							end
						end
					end

					ST_DONE: begin
						if (is_read_op) begin
							stat_rd_data <= data_shift;
						end
						stat_busy <= 1'b0;
						stat_done <= 1'b1;
						state     <= ST_IDLE;
					end

					default: state <= ST_IDLE;
				endcase
	        end
        end
    end

endmodule
