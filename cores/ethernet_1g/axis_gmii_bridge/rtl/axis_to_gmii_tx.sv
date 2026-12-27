`timescale 1ns/1ps

module axis_to_gmii_tx #(
  parameter int MAX_FRAG_BYTES = 1496,
  parameter int FIFO_DEPTH     = 2048
) (
  input  logic        clk,
  input  logic        rst_n,

  // Client AXI4-Stream Slave Input
  input  logic [7:0]  s_axis_tdata,
  input  logic        s_axis_tvalid,
  output logic        s_axis_tready,
  input  logic        s_axis_tlast,
  input  logic        s_axis_tuser,

  // GMII Transmit Output (gated by sgmii_clk_en)
  input  logic        sgmii_clk_en,
  output logic [7:0]  gmii_txd,
  output logic        gmii_tx_en,
  output logic        gmii_tx_er,

  // Control, MAC, and Flow-Control Sideband
  input  logic        ctrl_tx_en,
  input  logic [47:0] cfg_local_mac,
  input  logic [47:0] cfg_remote_mac,
  input  logic        tx_paused,
  input  logic        req_send_xoff,
  input  logic        req_send_xon,
  output logic        ack_flow_ctrl,

  // Status & Statistics Pulses
  output logic        sts_tx_fifo_full,
  output logic        sts_tx_fifo_empty,
  output logic        inc_tx_pkt,
  output logic        inc_flow_tx
);

  localparam logic [15:0] TUNNEL_ETHERTYPE = 16'h88B5;

  logic [10:0] in_frag_cnt;
  logic        frag_force_last;
  logic        fifo_s_tvalid;
  logic        fifo_s_tready;
  logic        fifo_s_tlast;
  logic        fifo_s_tuser;

  assign frag_force_last = (in_frag_cnt == (MAX_FRAG_BYTES - 1));
  assign s_axis_tready   = ctrl_tx_en && fifo_s_tready;
  assign fifo_s_tvalid   = ctrl_tx_en && s_axis_tvalid;
  assign fifo_s_tlast    = s_axis_tlast || frag_force_last;
  assign fifo_s_tuser    = !s_axis_tlast && frag_force_last;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      in_frag_cnt <= 11'd0;
    end else if (s_axis_tvalid && s_axis_tready) begin
      if (s_axis_tlast || frag_force_last) begin
        in_frag_cnt <= 11'd0;
      end else begin
        in_frag_cnt <= in_frag_cnt + 11'd1;
      end
    end
  end

  logic [7:0]  fifo_m_tdata;
  logic        fifo_m_tvalid;
  logic        fifo_m_tready;
  logic        fifo_m_tlast;
  logic        fifo_m_tuser;

  assign sts_tx_fifo_full  = !fifo_s_tready;
  assign sts_tx_fifo_empty = !fifo_m_tvalid;

  xpm_fifo_axis #(
    .CDC_SYNC_STAGES    (2),
    .CLOCKING_MODE      ("common_clock"),
    .ECC_MODE           ("no_ecc"),
    .FIFO_DEPTH         (FIFO_DEPTH),
    .FIFO_MEMORY_TYPE   ("block"),
    .PACKET_FIFO        ("true"),
    .PROG_EMPTY_THRESH  (16),
    .PROG_FULL_THRESH   (FIFO_DEPTH - 64),
    .RD_DATA_COUNT_WIDTH($clog2(FIFO_DEPTH) + 1),
    .RELATED_CLOCKS     (0),
    .SIM_ASSERT_CHK     (0),
    .TDATA_WIDTH        (8),
    .TDEST_WIDTH        (1),
    .TID_WIDTH          (1),
    .TUSER_WIDTH        (1),
    .USE_ADV_FEATURES   ("0808"),
    .WR_DATA_COUNT_WIDTH($clog2(FIFO_DEPTH) + 1)
  ) u_tx_pkt_fifo (
    .s_aclk             (clk),
    .s_aresetn          (rst_n),
    .s_axis_tdata       (s_axis_tdata),
    .s_axis_tdest       (1'b0),
    .s_axis_tid         (1'b0),
    .s_axis_tkeep       (1'b1),
    .s_axis_tlast       (fifo_s_tlast),
    .s_axis_tstrb       (1'b1),
    .s_axis_tuser       (fifo_s_tuser),
    .s_axis_tvalid      (fifo_s_tvalid),
    .s_axis_tready      (fifo_s_tready),

    .m_aclk             (clk),
    .m_axis_tdata       (fifo_m_tdata),
    .m_axis_tdest       (),
    .m_axis_tid         (),
    .m_axis_tkeep       (),
    .m_axis_tlast       (fifo_m_tlast),
    .m_axis_tstrb       (),
    .m_axis_tuser       (fifo_m_tuser),
    .m_axis_tvalid      (fifo_m_tvalid),
    .m_axis_tready      (fifo_m_tready),

    .almost_empty_axis  (),
    .almost_full_axis   (),
    .dbiterr_axis       (),
    .prog_empty_axis    (),
    .prog_full_axis     (),
    .rd_data_count_axis (),
    .sbiterr_axis       (),
    .wr_data_count_axis (),
    .injectdbiterr_axis (1'b0),
    .injectsbiterr_axis (1'b0)
  );

  // Fragment metadata queue: {frag_is_eop, frag_len[10:0]}
  logic [10:0] len_cnt_acc;
  logic [11:0] frag_len_q [0:511];
  logic [8:0]  len_wr_ptr;
  logic [8:0]  len_rd_ptr;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      len_cnt_acc <= 11'd0;
      len_wr_ptr  <= 9'd0;
    end else if (fifo_s_tvalid && fifo_s_tready) begin
      if (fifo_s_tlast) begin
        frag_len_q[len_wr_ptr] <= {s_axis_tlast, len_cnt_acc + 11'd1};
        len_wr_ptr             <= len_wr_ptr + 9'd1;
        len_cnt_acc            <= 11'd0;
      end else begin
        len_cnt_acc <= len_cnt_acc + 11'd1;
      end
    end
  end
  function automatic logic [31:0] next_crc32(input logic [31:0] crc_in, input logic [7:0] d);
    logic [31:0] c;
    c = crc_in ^ {24'h0, d};
    for (int b = 0; b < 8; b++) begin
      if (c[0]) c = (c >> 1) ^ 32'hEDB88320;
      else      c = (c >> 1);
    end
    return c;
  endfunction

  typedef enum logic [2:0] {
    ST_IDLE,
    ST_PREAMBLE,
    ST_HEADER,
    ST_PAYLOAD,
    ST_PAD,
    ST_FCS,
    ST_IPG
  } tx_state_e;

  tx_state_e   state;
  logic [4:0]  byte_idx;
  logic [15:0] cur_payload_len;
  logic        cur_is_eop;
  logic [15:0] bytes_sent;
  logic        cur_is_ctrl;
  logic [1:0]  cur_ctrl_op;
  logic [7:0]  seq_num;
  logic        tx_frag_is_sop;
  logic [31:0] crc_reg;
  logic [31:0] fcs_final;
  logic [7:0]  hdr_byte;
  logic [7:0]  tx_flags;

  assign tx_flags = cur_is_ctrl ? {3'b000, cur_ctrl_op, 1'b1, 2'b00}
                                : {6'b000000, tx_frag_is_sop, cur_is_eop};

  always_comb begin
    case (byte_idx)
      5'd0:  hdr_byte = cfg_remote_mac[47:40];
      5'd1:  hdr_byte = cfg_remote_mac[39:32];
      5'd2:  hdr_byte = cfg_remote_mac[31:24];
      5'd3:  hdr_byte = cfg_remote_mac[23:16];
      5'd4:  hdr_byte = cfg_remote_mac[15:8];
      5'd5:  hdr_byte = cfg_remote_mac[7:0];
      5'd6:  hdr_byte = cfg_local_mac[47:40];
      5'd7:  hdr_byte = cfg_local_mac[39:32];
      5'd8:  hdr_byte = cfg_local_mac[31:24];
      5'd9:  hdr_byte = cfg_local_mac[23:16];
      5'd10: hdr_byte = cfg_local_mac[15:8];
      5'd11: hdr_byte = cfg_local_mac[7:0];
      5'd12: hdr_byte = TUNNEL_ETHERTYPE[15:8];
      5'd13: hdr_byte = TUNNEL_ETHERTYPE[7:0];
      5'd14: hdr_byte = tx_flags;
      5'd15: hdr_byte = cur_is_ctrl ? 8'h00 : seq_num;
      5'd16: hdr_byte = cur_payload_len[15:8];
      5'd17: hdr_byte = cur_payload_len[7:0];
      default: hdr_byte = 8'h00;
    endcase
  end

  assign fifo_m_tready = sgmii_clk_en && (state == ST_PAYLOAD) && !cur_is_ctrl;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state           <= ST_IDLE;
      byte_idx        <= 5'd0;
      cur_payload_len <= 16'd0;
      cur_is_eop      <= 1'b1;
      bytes_sent      <= 16'd0;
      cur_is_ctrl     <= 1'b0;
      cur_ctrl_op     <= 2'b00;
      seq_num         <= 8'd0;
      tx_frag_is_sop  <= 1'b1;
      crc_reg         <= 32'hFFFFFFFF;
      gmii_txd        <= 8'h00;
      gmii_tx_en      <= 1'b0;
      gmii_tx_er      <= 1'b0;
      len_rd_ptr      <= 9'd0;
      ack_flow_ctrl   <= 1'b0;
      inc_tx_pkt      <= 1'b0;
      inc_flow_tx     <= 1'b0;
    end else begin
      ack_flow_ctrl <= 1'b0;
      inc_tx_pkt    <= 1'b0;
      inc_flow_tx   <= 1'b0;

      if (sgmii_clk_en) begin
        case (state)
          ST_IDLE: begin
            gmii_tx_en <= 1'b0;
            gmii_tx_er <= 1'b0;
            gmii_txd   <= 8'h00;

            if (req_send_xoff || req_send_xon) begin
              cur_is_ctrl     <= 1'b1;
              cur_ctrl_op     <= req_send_xoff ? 2'b01 : 2'b10;
              cur_payload_len <= 16'd0;
              cur_is_eop      <= 1'b1;
              ack_flow_ctrl   <= 1'b1;
              inc_flow_tx     <= 1'b1;
              byte_idx        <= 5'd0;
              state           <= ST_PREAMBLE;
            end else if (ctrl_tx_en && !tx_paused && fifo_m_tvalid && (len_rd_ptr != len_wr_ptr)) begin
              cur_is_ctrl     <= 1'b0;
              cur_ctrl_op     <= 2'b00;
              cur_is_eop      <= frag_len_q[len_rd_ptr][11];
              cur_payload_len <= {5'd0, frag_len_q[len_rd_ptr][10:0]};
              len_rd_ptr      <= len_rd_ptr + 9'd1;
              inc_tx_pkt      <= 1'b1;
              byte_idx        <= 5'd0;
              state           <= ST_PREAMBLE;
            end
          end

          ST_PREAMBLE: begin
            gmii_tx_en <= 1'b1;
            gmii_tx_er <= 1'b0;
            if (byte_idx < 5'd7) begin
              gmii_txd <= 8'h55;
              byte_idx <= byte_idx + 5'd1;
            end else begin
              gmii_txd <= 8'hD5;
              byte_idx <= 5'd0;
              crc_reg  <= 32'hFFFFFFFF;
              state    <= ST_HEADER;
            end
          end

          ST_HEADER: begin
            gmii_tx_en <= 1'b1;
            gmii_txd   <= hdr_byte;
            crc_reg    <= next_crc32(crc_reg, hdr_byte);
            if (byte_idx == 5'd17) begin
              byte_idx   <= 5'd0;
              bytes_sent <= 16'd0;
              if (cur_is_ctrl) begin
                state <= ST_PAD;
              end else begin
                state <= ST_PAYLOAD;
              end
            end else begin
              byte_idx <= byte_idx + 5'd1;
            end
          end

          ST_PAYLOAD: begin
            gmii_tx_en <= 1'b1;
            gmii_txd   <= fifo_m_tdata;
            crc_reg    <= next_crc32(crc_reg, fifo_m_tdata);
            bytes_sent <= bytes_sent + 16'd1;

            if (bytes_sent + 16'd1 == cur_payload_len) begin
              seq_num        <= seq_num + 8'd1;
              tx_frag_is_sop <= cur_is_eop;
              if (cur_payload_len < 16'd42) begin
                state <= ST_PAD;
              end else begin
                byte_idx <= 5'd0;
                state    <= ST_FCS;
              end
            end
          end

          ST_PAD: begin
            gmii_tx_en <= 1'b1;
            gmii_txd   <= 8'h00;
            crc_reg    <= next_crc32(crc_reg, 8'h00);
            bytes_sent <= bytes_sent + 16'd1;

            if (bytes_sent + 16'd1 == 16'd42) begin
              byte_idx <= 5'd0;
              state    <= ST_FCS;
            end
          end

          ST_FCS: begin
            gmii_tx_en <= 1'b1;
            fcs_final   = ~crc_reg;
            case (byte_idx)
              5'd0: gmii_txd <= fcs_final[7:0];
              5'd1: gmii_txd <= fcs_final[15:8];
              5'd2: gmii_txd <= fcs_final[23:16];
              5'd3: gmii_txd <= fcs_final[31:24];
              default: gmii_txd <= 8'h00;
            endcase
            if (byte_idx == 5'd3) begin
              byte_idx <= 5'd0;
              state    <= ST_IPG;
            end else begin
              byte_idx <= byte_idx + 5'd1;
            end
          end

          ST_IPG: begin
            gmii_tx_en <= 1'b0;
            gmii_tx_er <= 1'b0;
            gmii_txd   <= 8'h00;
            if (byte_idx == 5'd11) begin
              byte_idx <= 5'd0;
              state    <= ST_IDLE;
            end else begin
              byte_idx <= byte_idx + 5'd1;
            end
          end

          default: state <= ST_IDLE;
        endcase
      end
    end
  end

endmodule
