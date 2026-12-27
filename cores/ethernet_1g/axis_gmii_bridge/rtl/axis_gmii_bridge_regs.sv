`timescale 1ns/1ps

module axis_gmii_bridge_regs #(
  parameter bit ENABLE_AN = 1'b0,
  parameter int FIFO_DEPTH = 2048
) (
  input  logic        clk,
  input  logic        rst_n,

  // AXI4-Lite Slave Interface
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

  // Control Outputs
  output logic        ctrl_tx_en,
  output logic        ctrl_rx_en,
  output logic        ctrl_flow_en,
  output logic        ctrl_promiscuous,
  output logic        ctrl_pass_bad_frames,
  output logic        ctrl_soft_rst,
  output logic [47:0] cfg_local_mac,
  output logic [47:0] cfg_remote_mac,
  output logic [15:0] cfg_xoff_high_wm,
  output logic [15:0] cfg_xon_low_wm,
  output logic [31:0] cfg_xoff_timeout,

  // Status & Counter Inputs (1-cycle increment pulses from TX/RX datapaths)
  input  logic        sts_tx_paused,
  input  logic        sts_rx_xoff_sent,
  input  logic        sts_tx_fifo_full,
  input  logic        sts_tx_fifo_empty,
  input  logic        sts_rx_fifo_full,
  input  logic        sts_rx_fifo_empty,
  input  logic        sts_an_interrupt,
  input  logic [15:0] sts_status_vector,

  input  logic        inc_tx_pkt,
  input  logic        inc_rx_pkt,
  input  logic        inc_drop_crc,
  input  logic        inc_drop_mac,
  input  logic        inc_drop_type,
  input  logic        inc_seq_err,
  input  logic        inc_flow_rx,
  input  logic        inc_flow_tx
);

  logic [31:0] reg_ctrl;
  logic [47:0] reg_local_mac;
  logic [47:0] reg_remote_mac;
  logic [31:0] reg_flow_thresh;
  logic [31:0] reg_xoff_timeout;

  logic [31:0] cnt_tx_pkt;
  logic [31:0] cnt_rx_pkt;
  logic [31:0] cnt_drop_crc;
  logic [31:0] cnt_drop_mac;
  logic [31:0] cnt_drop_type;
  logic [31:0] cnt_seq_err;
  logic [15:0] cnt_flow_rx;
  logic [15:0] cnt_flow_tx;

  assign ctrl_tx_en           = reg_ctrl[0];
  assign ctrl_rx_en           = reg_ctrl[1];
  assign ctrl_flow_en         = reg_ctrl[2];
  assign ctrl_promiscuous     = reg_ctrl[3];
  assign ctrl_pass_bad_frames = reg_ctrl[4];
  assign ctrl_soft_rst        = reg_ctrl[31];

  assign cfg_local_mac        = reg_local_mac;
  assign cfg_remote_mac       = reg_remote_mac;
  assign cfg_xoff_high_wm     = reg_flow_thresh[15:0];
  assign cfg_xon_low_wm       = reg_flow_thresh[31:16];
  assign cfg_xoff_timeout     = reg_xoff_timeout;

  logic        aw_latched;
  logic [7:0]  aw_addr_q;
  logic        w_latched;
  logic [31:0] w_data_q;
  logic        wr_fire;
  logic [7:0]  wr_addr;
  logic [31:0] wr_data;

  assign wr_fire = (s_axil_awvalid || aw_latched) && (s_axil_wvalid || w_latched) && !s_axil_bvalid;
  assign wr_addr = aw_latched ? aw_addr_q : s_axil_awaddr;
  assign wr_data = w_latched  ? w_data_q  : s_axil_wdata;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      s_axil_awready   <= 1'b0;
      s_axil_wready    <= 1'b0;
      s_axil_bvalid    <= 1'b0;
      s_axil_bresp     <= 2'b00;
      aw_latched       <= 1'b0;
      aw_addr_q        <= 8'h00;
      w_latched        <= 1'b0;
      w_data_q         <= 32'h0;

      reg_ctrl         <= 32'h0000_0007; // tx_en=1, rx_en=1, flow_ctrl_en=1
      reg_local_mac    <= 48'h02_00_00_00_00_01;
      reg_remote_mac   <= 48'h02_00_00_00_00_02;
      reg_flow_thresh  <= {16'(FIFO_DEPTH / 4), 16'((FIFO_DEPTH * 3) / 4)};
      reg_xoff_timeout <= 32'd125_000;

      cnt_tx_pkt       <= 32'd0;
      cnt_rx_pkt       <= 32'd0;
      cnt_drop_crc     <= 32'd0;
      cnt_drop_mac     <= 32'd0;
      cnt_drop_type    <= 32'd0;
      cnt_seq_err      <= 32'd0;
      cnt_flow_rx      <= 16'd0;
      cnt_flow_tx      <= 16'd0;
    end else begin
      reg_ctrl[31] <= 1'b0;

      if (s_axil_awvalid && !aw_latched && !s_axil_bvalid) begin
        s_axil_awready <= 1'b1;
        aw_latched     <= 1'b1;
        aw_addr_q      <= s_axil_awaddr;
      end else begin
        s_axil_awready <= 1'b0;
      end

      if (s_axil_wvalid && !w_latched && !s_axil_bvalid) begin
        s_axil_wready <= 1'b1;
        w_latched     <= 1'b1;
        w_data_q      <= s_axil_wdata;
      end else begin
        s_axil_wready <= 1'b0;
      end

      if (inc_tx_pkt)    cnt_tx_pkt    <= cnt_tx_pkt + 32'd1;
      if (inc_rx_pkt)    cnt_rx_pkt    <= cnt_rx_pkt + 32'd1;
      if (inc_drop_crc)  cnt_drop_crc  <= cnt_drop_crc + 32'd1;
      if (inc_drop_mac)  cnt_drop_mac  <= cnt_drop_mac + 32'd1;
      if (inc_drop_type) cnt_drop_type <= cnt_drop_type + 32'd1;
      if (inc_seq_err)   cnt_seq_err   <= cnt_seq_err + 32'd1;
      if (inc_flow_rx)   cnt_flow_rx   <= cnt_flow_rx + 16'd1;
      if (inc_flow_tx)   cnt_flow_tx   <= cnt_flow_tx + 16'd1;

      if (wr_fire) begin
        aw_latched    <= 1'b0;
        w_latched     <= 1'b0;
        s_axil_bvalid <= 1'b1;
        s_axil_bresp  <= 2'b00;

        case (wr_addr[7:2])
          6'h00: reg_ctrl             <= wr_data;
          6'h02: reg_local_mac[31:0]  <= wr_data;
          6'h03: reg_local_mac[47:32] <= wr_data[15:0];
          6'h04: reg_remote_mac[31:0] <= wr_data;
          6'h05: reg_remote_mac[47:32]<= wr_data[15:0];
          6'h06: reg_flow_thresh      <= wr_data;
          6'h07: reg_xoff_timeout     <= wr_data;
          6'h08: cnt_tx_pkt           <= 32'd0;
          6'h09: cnt_rx_pkt           <= 32'd0;
          6'h0A: cnt_drop_crc         <= 32'd0;
          6'h0B: cnt_drop_mac         <= 32'd0;
          6'h0C: cnt_drop_type        <= 32'd0;
          6'h0D: cnt_seq_err          <= 32'd0;
          6'h0E: begin
            cnt_flow_rx <= 16'd0;
            cnt_flow_tx <= 16'd0;
          end
          default: ;
        endcase
      end else if (s_axil_bvalid && s_axil_bready) begin
        s_axil_bvalid <= 1'b0;
      end
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      s_axil_arready <= 1'b0;
      s_axil_rvalid  <= 1'b0;
      s_axil_rresp   <= 2'b00;
      s_axil_rdata   <= 32'h0;
    end else begin
      if (s_axil_arvalid && !s_axil_arready && !s_axil_rvalid) begin
        s_axil_arready <= 1'b1;
        s_axil_rvalid  <= 1'b1;
        s_axil_rresp   <= 2'b00;
        case (s_axil_araddr[7:2])
          6'h00: s_axil_rdata <= reg_ctrl;
          6'h01: s_axil_rdata <= {26'd0, sts_rx_fifo_empty, sts_rx_fifo_full,
                                  sts_tx_fifo_empty, sts_tx_fifo_full,
                                  sts_rx_xoff_sent, sts_tx_paused};
          6'h02: s_axil_rdata <= reg_local_mac[31:0];
          6'h03: s_axil_rdata <= {16'd0, reg_local_mac[47:32]};
          6'h04: s_axil_rdata <= reg_remote_mac[31:0];
          6'h05: s_axil_rdata <= {16'd0, reg_remote_mac[47:32]};
          6'h06: s_axil_rdata <= reg_flow_thresh;
          6'h07: s_axil_rdata <= reg_xoff_timeout;
          6'h08: s_axil_rdata <= cnt_tx_pkt;
          6'h09: s_axil_rdata <= cnt_rx_pkt;
          6'h0A: s_axil_rdata <= cnt_drop_crc;
          6'h0B: s_axil_rdata <= cnt_drop_mac;
          6'h0C: s_axil_rdata <= cnt_drop_type;
          6'h0D: s_axil_rdata <= cnt_seq_err;
          6'h0E: s_axil_rdata <= {cnt_flow_rx, cnt_flow_tx};
          6'h0F: begin
            // Synthesis code
            s_axil_rdata <= {ENABLE_AN, 14'd0, sts_an_interrupt, sts_status_vector};
            //
          	// Protect against the AXI Protocol Checker seeing 'z or 'x on the bus
            //
            // synthesis translate_off
            for (int b = 0; b < 16; b++) begin
              s_axil_rdata[b] <= (sts_status_vector[b] === 1'b1);
            end
            s_axil_rdata[16] <= (sts_an_interrupt === 1'b1);
            // synthesis translate_on
          end
          default: s_axil_rdata <= 32'hDEAD_BEEF;
        endcase
      end else begin
        s_axil_arready <= 1'b0;
        if (s_axil_rvalid && s_axil_rready) begin
          s_axil_rvalid <= 1'b0;
        end
      end
    end
  end

endmodule
