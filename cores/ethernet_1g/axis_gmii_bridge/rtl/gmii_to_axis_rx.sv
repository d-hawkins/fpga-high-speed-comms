`timescale 1ns/1ps

module gmii_to_axis_rx #(
  parameter int MAX_FRAG_BYTES = 1496,
  parameter int FIFO_DEPTH     = 2048
) (
  input  logic        clk,
  input  logic        rst_n,

  // GMII Receive Input (gated by sgmii_clk_en)
  input  logic        sgmii_clk_en,
  input  logic [7:0]  gmii_rxd,
  input  logic        gmii_rx_dv,
  input  logic        gmii_rx_er,

  // Client AXI4-Stream Master Output
  output logic [7:0]  m_axis_tdata,
  output logic        m_axis_tvalid,
  input  logic        m_axis_tready,
  output logic        m_axis_tlast,
  output logic        m_axis_tuser,

  // Control, MAC, and Flow-Control Sideband
  input  logic        ctrl_rx_en,
  input  logic        ctrl_flow_en,
  input  logic        ctrl_promiscuous,
  input  logic        ctrl_pass_bad_frames,
  input  logic [47:0] cfg_local_mac,
  input  logic [15:0] cfg_xoff_high_wm,
  input  logic [15:0] cfg_xon_low_wm,
  input  logic [31:0] cfg_xoff_timeout,

  output logic        tx_paused,
  output logic        sts_rx_xoff_sent,
  output logic        req_send_xoff,
  output logic        req_send_xon,
  input  logic        ack_flow_ctrl,

  // Status & Statistics Pulses
  output logic        sts_rx_fifo_full,
  output logic        sts_rx_fifo_empty,
  output logic        inc_rx_pkt,
  output logic        inc_drop_crc,
  output logic        inc_drop_mac,
  output logic        inc_drop_type,
  output logic        inc_seq_err,
  output logic        inc_flow_rx
);

  localparam logic [15:0] TUNNEL_ETHERTYPE = 16'h88B5;
  localparam logic [31:0] CRC32_MAGIC_GOOD = 32'hDEBB20E3;

  function automatic logic [31:0] next_crc32(input logic [31:0] crc_in, input logic [7:0] d);
    logic [31:0] c;
    c = crc_in ^ {24'h0, d};
    for (int b = 0; b < 8; b++) begin
      if (c[0]) c = (c >> 1) ^ 32'hEDB88320;
      else      c = (c >> 1);
    end
    return c;
  endfunction

  typedef enum logic [1:0] {
    RX_IDLE,
    RX_HEADER,
    RX_PAYLOAD,
    RX_WAIT_EOF
  } rx_state_e;

  rx_state_e   rx_state;
  logic [4:0]  hdr_idx;
  logic [47:0] rx_dst_mac;
  logic [15:0] rx_ethertype;
  logic [7:0]  rx_flags;
  logic [7:0]  rx_seq_num;
  logic [15:0] rx_payload_len;
  logic [15:0] rx_byte_cnt;
  logic [31:0] rx_crc;
  logic        rx_er_latched;
  logic        rx_dv_d;
  logic        rx_bytes_pushed;

  logic [7:0]  exp_seq_num;
  logic        seq_initialized;
  logic [1:0]  last_ctrl_op;

  // Byte-stream FIFO signals (writes on-the-fly at GMII line rate)
  logic [7:0]  fifo_s_tdata;
  logic        fifo_s_tvalid;
  logic        fifo_s_tready;
  logic        fifo_s_tlast;

  logic [7:0]  fifo_m_tdata;
  logic        fifo_m_tvalid;
  logic        fifo_m_tready;
  logic        fifo_m_tlast;
  logic [$clog2(FIFO_DEPTH):0] fifo_wr_count;

  // Per-frame verdict metadata queue: {keep_pkt, bad_flag, pkt_eop}
  logic [2:0]  meta_q [0:511];
  logic [8:0]  meta_wr_ptr;
  logic [8:0]  meta_rd_ptr;
  logic        meta_empty;

  assign meta_empty        = (meta_wr_ptr == meta_rd_ptr);
  assign sts_rx_fifo_full  = !fifo_s_tready;
  assign sts_rx_fifo_empty = !m_axis_tvalid;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      rx_state        <= RX_IDLE;
      hdr_idx         <= 5'd0;
      rx_dst_mac      <= 48'd0;
      rx_ethertype    <= 16'd0;
      rx_flags        <= 8'd0;
      rx_seq_num      <= 8'd0;
      rx_payload_len  <= 16'd0;
      rx_byte_cnt     <= 16'd0;
      rx_crc          <= 32'hFFFFFFFF;
      rx_er_latched   <= 1'b0;
      rx_dv_d         <= 1'b0;
      rx_bytes_pushed <= 1'b0;
      exp_seq_num     <= 8'd0;
      seq_initialized <= 1'b0;
      last_ctrl_op    <= 2'b00;
      fifo_s_tdata    <= 8'd0;
      fifo_s_tvalid   <= 1'b0;
      fifo_s_tlast    <= 1'b0;
      meta_wr_ptr     <= 9'd0;
      inc_rx_pkt      <= 1'b0;
      inc_drop_crc    <= 1'b0;
      inc_drop_mac    <= 1'b0;
      inc_drop_type   <= 1'b0;
      inc_seq_err     <= 1'b0;
      inc_flow_rx     <= 1'b0;
    end else begin
      inc_rx_pkt    <= 1'b0;
      inc_drop_crc  <= 1'b0;
      inc_drop_mac  <= 1'b0;
      inc_drop_type <= 1'b0;
      inc_seq_err   <= 1'b0;
      inc_flow_rx   <= 1'b0;

      if (fifo_s_tvalid && fifo_s_tready) begin
        fifo_s_tvalid <= 1'b0;
        fifo_s_tlast  <= 1'b0;
      end

      if (sgmii_clk_en) begin
        rx_dv_d <= gmii_rx_dv;

        // End-of-frame falling edge of gmii_rx_dv
        if (rx_dv_d && !gmii_rx_dv && (rx_state != RX_IDLE)) begin
          logic is_ctrl_f;
          logic mac_ok_f;
          logic type_ok_f;
          logic len_ok_f;
          logic crc_ok_f;
          logic frame_good;
          logic keep_frame;

          is_ctrl_f  = rx_flags[2];
          mac_ok_f   = ctrl_promiscuous || (rx_dst_mac == cfg_local_mac);
          type_ok_f  = (rx_ethertype == TUNNEL_ETHERTYPE);
          len_ok_f   = is_ctrl_f ? (rx_payload_len == 16'd0)
                                 : ((rx_payload_len >= 16'd1) && (rx_payload_len <= MAX_FRAG_BYTES));
          crc_ok_f   = (!rx_er_latched) && (rx_crc == CRC32_MAGIC_GOOD);
          frame_good = mac_ok_f && type_ok_f && len_ok_f && crc_ok_f;
          keep_frame = !is_ctrl_f && rx_bytes_pushed && (frame_good || ctrl_pass_bad_frames);

          if (!mac_ok_f) begin
            inc_drop_mac <= 1'b1;
          end else if (!type_ok_f || !len_ok_f) begin
            inc_drop_type <= 1'b1;
          end else if (!crc_ok_f) begin
            inc_drop_crc <= 1'b1;
          end else if (is_ctrl_f) begin
            inc_flow_rx  <= 1'b1;
            last_ctrl_op <= rx_flags[4:3];
          end else begin
            if (rx_flags[0]) inc_rx_pkt <= 1'b1;
            if (seq_initialized && (rx_seq_num != exp_seq_num)) begin
              inc_seq_err <= 1'b1;
            end
            exp_seq_num     <= rx_seq_num + 8'd1;
            seq_initialized <= 1'b1;
          end

          if (rx_bytes_pushed) begin
            meta_q[meta_wr_ptr] <= {keep_frame, !frame_good, rx_flags[0]};
            meta_wr_ptr         <= meta_wr_ptr + 9'd1;
          end
          rx_state <= RX_IDLE;
        end else begin
          case (rx_state)
            RX_IDLE: begin
              if (ctrl_rx_en && gmii_rx_dv && !gmii_rx_er && (gmii_rxd == 8'hD5)) begin
                hdr_idx         <= 5'd0;
                rx_crc          <= 32'hFFFFFFFF;
                rx_er_latched   <= 1'b0;
                rx_bytes_pushed <= 1'b0;
                rx_state        <= RX_HEADER;
              end
            end

            RX_HEADER: begin
              if (gmii_rx_dv) begin
                rx_crc <= next_crc32(rx_crc, gmii_rxd);
                if (gmii_rx_er) rx_er_latched <= 1'b1;
                case (hdr_idx)
                  5'd0:  rx_dst_mac[47:40]    <= gmii_rxd;
                  5'd1:  rx_dst_mac[39:32]    <= gmii_rxd;
                  5'd2:  rx_dst_mac[31:24]    <= gmii_rxd;
                  5'd3:  rx_dst_mac[23:16]    <= gmii_rxd;
                  5'd4:  rx_dst_mac[15:8]     <= gmii_rxd;
                  5'd5:  rx_dst_mac[7:0]      <= gmii_rxd;
                  5'd12: rx_ethertype[15:8]   <= gmii_rxd;
                  5'd13: rx_ethertype[7:0]    <= gmii_rxd;
                  5'd14: rx_flags             <= gmii_rxd;
                  5'd15: rx_seq_num           <= gmii_rxd;
                  5'd16: rx_payload_len[15:8] <= gmii_rxd;
                  5'd17: begin
                    rx_payload_len[7:0] <= gmii_rxd;
                    rx_byte_cnt         <= 16'd0;
                    if (rx_flags[2] || ({rx_payload_len[15:8], gmii_rxd} == 16'd0) ||
                        ({rx_payload_len[15:8], gmii_rxd} > MAX_FRAG_BYTES)) begin
                      rx_state <= RX_WAIT_EOF;
                    end else begin
                      rx_state <= RX_PAYLOAD;
                    end
                  end
                  default: ;
                endcase
                hdr_idx <= hdr_idx + 5'd1;
              end else begin
                rx_state <= RX_IDLE;
              end
            end

            RX_PAYLOAD: begin
              if (gmii_rx_dv) begin
                rx_crc <= next_crc32(rx_crc, gmii_rxd);
                if (gmii_rx_er) rx_er_latched <= 1'b1;
                if (rx_byte_cnt < rx_payload_len) begin
                  fifo_s_tdata    <= gmii_rxd;
                  fifo_s_tvalid   <= 1'b1;
                  fifo_s_tlast    <= (rx_byte_cnt + 16'd1 == rx_payload_len);
                  rx_bytes_pushed <= 1'b1;
                  rx_byte_cnt     <= rx_byte_cnt + 16'd1;
                  if (rx_byte_cnt + 16'd1 == rx_payload_len) begin
                    rx_state <= RX_WAIT_EOF;
                  end
                end else begin
                  rx_state <= RX_WAIT_EOF;
                end
              end
            end

            RX_WAIT_EOF: begin
              if (gmii_rx_dv) begin
                rx_crc <= next_crc32(rx_crc, gmii_rxd);
                if (gmii_rx_er) rx_er_latched <= 1'b1;
              end
            end

            default: rx_state <= RX_IDLE;
          endcase
        end
      end
    end
  end
  xpm_fifo_axis #(
    .CDC_SYNC_STAGES    (2),
    .CLOCKING_MODE      ("common_clock"),
    .ECC_MODE           ("no_ecc"),
    .FIFO_DEPTH         (FIFO_DEPTH),
    .FIFO_MEMORY_TYPE   ("block"),
    .PACKET_FIFO        ("false"),
    .PROG_EMPTY_THRESH  (16),
    .PROG_FULL_THRESH   (FIFO_DEPTH - 64),
    .RD_DATA_COUNT_WIDTH($clog2(FIFO_DEPTH) + 1),
    .RELATED_CLOCKS     (0),
    .SIM_ASSERT_CHK     (0),
    .TDATA_WIDTH        (8),
    .TDEST_WIDTH        (1),
    .TID_WIDTH          (1),
    .TUSER_WIDTH        (1),
    .USE_ADV_FEATURES   ("080C"),
    .WR_DATA_COUNT_WIDTH($clog2(FIFO_DEPTH) + 1)
  ) u_rx_pkt_fifo (
    .s_aclk             (clk),
    .s_aresetn          (rst_n),
    .s_axis_tdata       (fifo_s_tdata),
    .s_axis_tdest       (1'b0),
    .s_axis_tid         (1'b0),
    .s_axis_tkeep       (1'b1),
    .s_axis_tlast       (fifo_s_tlast),
    .s_axis_tstrb       (1'b1),
    .s_axis_tuser       (1'b0),
    .s_axis_tvalid      (fifo_s_tvalid),
    .s_axis_tready      (fifo_s_tready),

    .m_aclk             (clk),
    .m_axis_tdata       (fifo_m_tdata),
    .m_axis_tdest       (),
    .m_axis_tid         (),
    .m_axis_tkeep       (),
    .m_axis_tlast       (fifo_m_tlast),
    .m_axis_tstrb       (),
    .m_axis_tuser       (),
    .m_axis_tvalid      (fifo_m_tvalid),
    .m_axis_tready      (fifo_m_tready),

    .almost_empty_axis  (),
    .almost_full_axis   (),
    .dbiterr_axis       (),
    .prog_empty_axis    (),
    .prog_full_axis     (),
    .rd_data_count_axis (),
    .sbiterr_axis       (),
    .wr_data_count_axis (fifo_wr_count),
    .injectdbiterr_axis (1'b0),
    .injectsbiterr_axis (1'b0)
  );

  logic cur_keep;
  logic cur_bad;
  logic cur_eop;
  assign {cur_keep, cur_bad, cur_eop} = meta_q[meta_rd_ptr];

  assign m_axis_tdata  = fifo_m_tdata;
  assign m_axis_tvalid = !meta_empty && cur_keep && fifo_m_tvalid;
  assign m_axis_tlast  = fifo_m_tlast && cur_eop;
  assign m_axis_tuser  = fifo_m_tlast && cur_bad;
  assign fifo_m_tready = !meta_empty && (cur_keep ? m_axis_tready : 1'b1);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      meta_rd_ptr <= 9'd0;
    end else if (!meta_empty && fifo_m_tvalid && fifo_m_tready && fifo_m_tlast) begin
      meta_rd_ptr <= meta_rd_ptr + 9'd1;
    end
  end

  logic [31:0] pause_wdt_cnt;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      tx_paused        <= 1'b0;
      pause_wdt_cnt    <= 32'd0;
      sts_rx_xoff_sent <= 1'b0;
      req_send_xoff    <= 1'b0;
      req_send_xon     <= 1'b0;
    end else begin
      if (ack_flow_ctrl) begin
        req_send_xoff <= 1'b0;
        req_send_xon  <= 1'b0;
      end

      if (inc_flow_rx) begin
        if (last_ctrl_op == 2'b01) begin
          tx_paused     <= 1'b1;
          pause_wdt_cnt <= 32'd0;
        end else if (last_ctrl_op == 2'b10) begin
          tx_paused     <= 1'b0;
          pause_wdt_cnt <= 32'd0;
        end
      end else if (tx_paused) begin
        if (cfg_xoff_timeout != 32'd0 && pause_wdt_cnt >= cfg_xoff_timeout) begin
          tx_paused     <= 1'b0;
          pause_wdt_cnt <= 32'd0;
        end else begin
          pause_wdt_cnt <= pause_wdt_cnt + 32'd1;
        end
      end

      if (ctrl_flow_en) begin
        if (!sts_rx_xoff_sent && (fifo_wr_count >= cfg_xoff_high_wm)) begin
          sts_rx_xoff_sent <= 1'b1;
          req_send_xoff    <= 1'b1;
          req_send_xon     <= 1'b0;
        end else if (sts_rx_xoff_sent && (fifo_wr_count <= cfg_xon_low_wm)) begin
          sts_rx_xoff_sent <= 1'b0;
          req_send_xon     <= 1'b1;
          req_send_xoff    <= 1'b0;
        end
      end else begin
        sts_rx_xoff_sent <= 1'b0;
        req_send_xoff    <= 1'b0;
        req_send_xon     <= 1'b0;
      end
    end
  end

endmodule
