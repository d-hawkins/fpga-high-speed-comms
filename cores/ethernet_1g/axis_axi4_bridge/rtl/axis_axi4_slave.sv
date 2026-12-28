`timescale 1ns/1ps

module axis_axi4_slave #(
  parameter int          S_AXI_ADDR_WIDTH  = 64,
  parameter int          S_AXI_DATA_WIDTH  = 64,
  parameter int          S_AXI_ID_WIDTH    = 4,
  parameter int          MAX_PAYLOAD_BYTES = 1472,
  parameter logic [63:0] S_ADDR_BASE       = 64'h0000_0000_0000_0000,
  parameter logic [63:0] S_ADDR_SIZE       = 64'h0000_0000_0000_0000 // 0 = unrestricted
) (
  input  logic                        aclk,
  input  logic                        aresetn,

  // AXI4 Full Slave Interface (from internal FPGA fabric master)
  input  logic [S_AXI_ID_WIDTH-1:0]   s_axi_awid,
  input  logic [S_AXI_ADDR_WIDTH-1:0] s_axi_awaddr,
  input  logic [7:0]                  s_axi_awlen,
  input  logic [2:0]                  s_axi_awsize,
  input  logic [1:0]                  s_axi_awburst,
  input  logic [3:0]                  s_axi_awcache,
  input  logic [2:0]                  s_axi_awprot,
  input  logic                        s_axi_awvalid,
  output logic                        s_axi_awready,

  input  logic [S_AXI_DATA_WIDTH-1:0] s_axi_wdata,
  input  logic [(S_AXI_DATA_WIDTH/8)-1:0] s_axi_wstrb,
  input  logic                        s_axi_wlast,
  input  logic                        s_axi_wvalid,
  output logic                        s_axi_wready,

  output logic [S_AXI_ID_WIDTH-1:0]   s_axi_bid,
  output logic [1:0]                  s_axi_bresp,
  output logic                        s_axi_bvalid,
  input  logic                        s_axi_bready,

  input  logic [S_AXI_ID_WIDTH-1:0]   s_axi_arid,
  input  logic [S_AXI_ADDR_WIDTH-1:0] s_axi_araddr,
  input  logic [7:0]                  s_axi_arlen,
  input  logic [2:0]                  s_axi_arsize,
  input  logic [1:0]                  s_axi_arburst,
  input  logic [3:0]                  s_axi_arcache,
  input  logic [2:0]                  s_axi_arprot,
  input  logic                        s_axi_arvalid,
  output logic                        s_axi_arready,

  output logic [S_AXI_ID_WIDTH-1:0]   s_axi_rid,
  output logic [S_AXI_DATA_WIDTH-1:0] s_axi_rdata,
  output logic [1:0]                  s_axi_rresp,
  output logic                        s_axi_rlast,
  output logic                        s_axi_rvalid,
  input  logic                        s_axi_rready,

  // To axis_tunnel_framer
  output logic [7:0]                  m_req_opcode,
  output logic [7:0]                  m_req_tag,
  output logic [7:0]                  m_req_attr,
  output logic [15:0]                 m_req_byte_len,
  output logic [63:0]                 m_req_addr,
  output logic                        m_req_valid,
  input  logic                        m_req_ready,

  output logic [7:0]                  m_wdata_tdata,
  output logic                        m_wdata_tvalid,
  input  logic                        m_wdata_tready,
  output logic                        m_wdata_tlast,

  // From axis_tunnel_framer
  input  logic [7:0]                  s_rsp_opcode,
  input  logic [7:0]                  s_rsp_tag,
  input  logic [7:0]                  s_rsp_attr,
  input  logic [7:0]                  s_rsp_status,
  input  logic [15:0]                 s_rsp_byte_len,
  input  logic [63:0]                 s_rsp_addr,
  input  logic                        s_rsp_valid,
  output logic                        s_rsp_ready,

  input  logic [7:0]                  s_rdata_tdata,
  input  logic                        s_rdata_tvalid,
  output logic                        s_rdata_tready,
  input  logic                        s_rdata_tlast
);
  import axis_tunnel_pkg::*;

  localparam int DATA_BYTES      = S_AXI_DATA_WIDTH / 8;
  localparam int LANE_BITS       = (DATA_BYTES > 1) ? $clog2(DATA_BYTES) : 1;
  localparam int MAX_CHUNK_BYTES = (MAX_PAYLOAD_BYTES / DATA_BYTES) * DATA_BYTES;

  typedef enum logic [3:0] {
    ST_IDLE       = 4'd0,
    ST_W_REQ      = 4'd1,
    ST_W_GET_BEAT = 4'd2,
    ST_W_SEND     = 4'd3,
    ST_W_WAIT_RSP = 4'd4,
    ST_W_DRAIN    = 4'd5,
    ST_B_RESP     = 4'd6,
    ST_R_REQ      = 4'd7,
    ST_R_WAIT_RSP = 4'd8,
    ST_R_RECV     = 4'd9,
    ST_R_BEAT     = 4'd10
  } state_e;

  state_e                      state;
  logic [S_AXI_ID_WIDTH-1:0]   cur_id;
  logic [63:0]                 cur_addr;
  logic [7:0]                  cur_len;
  logic [2:0]                  cur_size;
  logic [1:0]                  cur_burst;
  logic [7:0]                  tag_cnt;

  logic [8:0]                  beats_rem;
  logic [8:0]                  chunk_beats;
  logic [8:0]                  chunk_beat_cnt;
  logic [15:0]                 chunk_bytes;
  logic [15:0]                 chunk_byte_cnt;

  logic [LANE_BITS-1:0]        lane_idx;
  logic [S_AXI_DATA_WIDTH-1:0] shift_data;
  logic [1:0]                  acc_axi_resp;
  logic                        rsp_has_payload;

  function automatic bit addr_in_range(logic [63:0] base_a, int unsigned total_bytes);
    logic [63:0] end_a;
    if (S_ADDR_SIZE == 64'd0) return 1'b1;
    end_a = base_a + 64'(total_bytes) - 64'd1;
    return (base_a >= S_ADDR_BASE) && (end_a <= (S_ADDR_BASE + S_ADDR_SIZE - 64'd1));
  endfunction

  function automatic logic [1:0] map_tunnel_resp(logic [7:0] sts);
    case (sts)
      TUNNEL_STS_OK:         return 2'b00; // OKAY
      TUNNEL_STS_ACCESS_ERR: return 2'b11; // DECERR
      default:               return 2'b10; // SLVERR
    endcase
  endfunction

  always_comb begin
    s_axi_awready  = (state == ST_IDLE);
    s_axi_arready  = (state == ST_IDLE) && !s_axi_awvalid;
    s_axi_wready   = (state == ST_W_GET_BEAT) || (state == ST_W_DRAIN);

    s_axi_bid      = cur_id;
    s_axi_bresp    = acc_axi_resp;
    s_axi_bvalid   = (state == ST_B_RESP);

    s_axi_rid      = cur_id;
    s_axi_rdata    = shift_data;
    s_axi_rresp    = acc_axi_resp;
    s_axi_rlast    = (state == ST_R_BEAT) && (beats_rem == 9'd1);
    s_axi_rvalid   = (state == ST_R_BEAT);

    m_req_opcode   = (state == ST_W_REQ) ? TUNNEL_OP_WRITE_REQ : TUNNEL_OP_READ_REQ;
    m_req_tag      = tag_cnt;
    m_req_attr     = {4'h0, cur_size, (cur_burst == 2'b00)};
    m_req_byte_len = chunk_bytes;
    m_req_addr     = cur_addr;
    m_req_valid    = (state == ST_W_REQ) || (state == ST_R_REQ);

    m_wdata_tdata  = shift_data[(lane_idx * 8) +: 8];
    m_wdata_tvalid = (state == ST_W_SEND);
    m_wdata_tlast  = (state == ST_W_SEND) && (chunk_byte_cnt + 16'd1 >= chunk_bytes);

    s_rsp_ready    = (state == ST_W_WAIT_RSP) || (state == ST_R_WAIT_RSP);
    s_rdata_tready = (state == ST_R_RECV);
  end

  always_ff @(posedge aclk) begin
    if (!aresetn) begin
      state           <= ST_IDLE;
      cur_id          <= '0;
      cur_addr        <= 64'd0;
      cur_len         <= 8'd0;
      cur_size        <= 3'd0;
      cur_burst       <= 2'b01;
      tag_cnt         <= 8'd1;
      beats_rem       <= 9'd0;
      chunk_beats     <= 9'd0;
      chunk_beat_cnt  <= 9'd0;
      chunk_bytes     <= 16'd0;
      chunk_byte_cnt  <= 16'd0;
      lane_idx        <= '0;
      shift_data      <= '0;
      acc_axi_resp    <= 2'b00;
      rsp_has_payload <= 1'b0;
    end else begin
      case (state)
        ST_IDLE: begin
          acc_axi_resp <= 2'b00;
          if (s_axi_awvalid && s_axi_awready) begin
            logic [63:0] addr_ext;
            int unsigned total_b;
            int unsigned c_beats;
            addr_ext  = '0;
            addr_ext[S_AXI_ADDR_WIDTH-1:0] = s_axi_awaddr;
            total_b   = (int'(s_axi_awlen) + 1) * DATA_BYTES;
            c_beats   = ((int'(s_axi_awlen) + 1) * DATA_BYTES > MAX_CHUNK_BYTES)
                        ? (MAX_CHUNK_BYTES / DATA_BYTES) : (int'(s_axi_awlen) + 1);
            cur_id         <= s_axi_awid;
            cur_addr       <= addr_ext;
            cur_len        <= s_axi_awlen;
            cur_size       <= s_axi_awsize;
            cur_burst      <= s_axi_awburst;
            beats_rem      <= 9'(int'(s_axi_awlen) + 1);
            chunk_beats    <= 9'(c_beats);
            chunk_beat_cnt <= 9'd0;
            chunk_bytes    <= 16'(c_beats * DATA_BYTES);
            chunk_byte_cnt <= 16'd0;

            if (!addr_in_range(addr_ext, total_b)) begin
              acc_axi_resp <= 2'b11; // DECERR
              state        <= ST_W_DRAIN;
            end else begin
              state <= ST_W_REQ;
            end
          end else if (s_axi_arvalid && s_axi_arready) begin
            logic [63:0] addr_ext;
            int unsigned total_b;
            int unsigned c_beats;
            addr_ext  = '0;
            addr_ext[S_AXI_ADDR_WIDTH-1:0] = s_axi_araddr;
            total_b   = (int'(s_axi_arlen) + 1) * DATA_BYTES;
            c_beats   = ((int'(s_axi_arlen) + 1) * DATA_BYTES > MAX_CHUNK_BYTES)
                        ? (MAX_CHUNK_BYTES / DATA_BYTES) : (int'(s_axi_arlen) + 1);
            cur_id         <= s_axi_arid;
            cur_addr       <= addr_ext;
            cur_len        <= s_axi_arlen;
            cur_size       <= s_axi_arsize;
            cur_burst      <= s_axi_arburst;
            beats_rem      <= 9'(int'(s_axi_arlen) + 1);
            chunk_beats    <= 9'(c_beats);
            chunk_beat_cnt <= 9'd0;
            chunk_bytes    <= 16'(c_beats * DATA_BYTES);
            chunk_byte_cnt <= 16'd0;

            if (!addr_in_range(addr_ext, total_b)) begin
              acc_axi_resp    <= 2'b11; // DECERR
              rsp_has_payload <= 1'b0;
              shift_data      <= '0;
              state           <= ST_R_BEAT;
            end else begin
              state <= ST_R_REQ;
            end
          end
        end

        ST_W_REQ: begin
          if (m_req_valid && m_req_ready) begin
            chunk_beat_cnt <= 9'd0;
            chunk_byte_cnt <= 16'd0;
            state          <= ST_W_GET_BEAT;
          end
        end

        ST_W_GET_BEAT: begin
          if (s_axi_wvalid && s_axi_wready) begin
            shift_data <= s_axi_wdata;
            lane_idx   <= '0;
            state      <= ST_W_SEND;
          end
        end

        ST_W_SEND: begin
          if (m_wdata_tvalid && m_wdata_tready) begin
            chunk_byte_cnt <= chunk_byte_cnt + 16'd1;
            if (lane_idx == LANE_BITS'(DATA_BYTES - 1)) begin
              lane_idx <= '0;
              if (chunk_beat_cnt + 9'd1 >= chunk_beats) begin
                state <= ST_W_WAIT_RSP;
              end else begin
                chunk_beat_cnt <= chunk_beat_cnt + 9'd1;
                state          <= ST_W_GET_BEAT;
              end
            end else begin
              lane_idx <= lane_idx + 1'b1;
            end
          end
        end

        ST_W_WAIT_RSP: begin
          if (s_rsp_valid && s_rsp_ready) begin
            logic [1:0] r_mapped;
            r_mapped = map_tunnel_resp(s_rsp_status);
            if (r_mapped != 2'b00 && acc_axi_resp == 2'b00) begin
              acc_axi_resp <= r_mapped;
            end
            tag_cnt <= tag_cnt + 8'd1;

            if (beats_rem <= chunk_beats) begin
              state <= ST_B_RESP;
            end else begin
              int unsigned rem_next;
              int unsigned c_beats;
              rem_next       = int'(beats_rem) - int'(chunk_beats);
              c_beats        = (rem_next * DATA_BYTES > MAX_CHUNK_BYTES)
                               ? (MAX_CHUNK_BYTES / DATA_BYTES) : rem_next;
              beats_rem      <= 9'(rem_next);
              chunk_beats    <= 9'(c_beats);
              chunk_bytes    <= 16'(c_beats * DATA_BYTES);
              if (cur_burst != 2'b00) begin
                cur_addr <= cur_addr + {48'd0, chunk_bytes};
              end
              state <= ST_W_REQ;
            end
          end
        end

        ST_W_DRAIN: begin
          if (s_axi_wvalid && s_axi_wready) begin
            if (beats_rem == 9'd1 || s_axi_wlast) begin
              state <= ST_B_RESP;
            end else begin
              beats_rem <= beats_rem - 9'd1;
            end
          end
        end

        ST_B_RESP: begin
          if (s_axi_bvalid && s_axi_bready) begin
            state <= ST_IDLE;
          end
        end

        ST_R_REQ: begin
          if (m_req_valid && m_req_ready) begin
            chunk_beat_cnt <= 9'd0;
            chunk_byte_cnt <= 16'd0;
            lane_idx       <= '0;
            shift_data     <= '0;
            state          <= ST_R_WAIT_RSP;
          end
        end

        ST_R_WAIT_RSP: begin
          if (s_rsp_valid && s_rsp_ready) begin
            logic [1:0] r_mapped;
            r_mapped = map_tunnel_resp(s_rsp_status);
            if (r_mapped != 2'b00 && acc_axi_resp == 2'b00) begin
              acc_axi_resp <= r_mapped;
            end
            tag_cnt         <= tag_cnt + 8'd1;
            rsp_has_payload <= (s_rsp_opcode == TUNNEL_OP_READ_RESP) && (s_rsp_byte_len > 16'd0);
            lane_idx        <= '0;
            shift_data      <= '0;
            if ((s_rsp_opcode == TUNNEL_OP_READ_RESP) && (s_rsp_byte_len > 16'd0)) begin
              state <= ST_R_RECV;
            end else begin
              state <= ST_R_BEAT;
            end
          end
        end

        ST_R_RECV: begin
          if (s_rdata_tvalid && s_rdata_tready) begin
            shift_data[(lane_idx * 8) +: 8] <= s_rdata_tdata;
            chunk_byte_cnt                  <= chunk_byte_cnt + 16'd1;
            if (lane_idx == LANE_BITS'(DATA_BYTES - 1)) begin
              lane_idx <= '0;
              state    <= ST_R_BEAT;
            end else begin
              lane_idx <= lane_idx + 1'b1;
            end
          end
        end

        ST_R_BEAT: begin
          if (s_axi_rvalid && s_axi_rready) begin
            beats_rem <= beats_rem - 9'd1;
            if (beats_rem == 9'd1) begin
              state <= ST_IDLE;
            end else if (acc_axi_resp == 2'b11 && !rsp_has_payload) begin
              // Local DECERR drain without Ethernet transaction
              shift_data <= '0;
              state      <= ST_R_BEAT;
            end else if (chunk_beat_cnt + 9'd1 >= chunk_beats) begin
              int unsigned rem_next;
              int unsigned c_beats;
              rem_next       = int'(beats_rem) - 1;
              c_beats        = (rem_next * DATA_BYTES > MAX_CHUNK_BYTES)
                               ? (MAX_CHUNK_BYTES / DATA_BYTES) : rem_next;
              chunk_beats    <= 9'(c_beats);
              chunk_beat_cnt <= 9'd0;
              chunk_bytes    <= 16'(c_beats * DATA_BYTES);
              chunk_byte_cnt <= 16'd0;
              if (cur_burst != 2'b00) begin
                cur_addr <= cur_addr + {48'd0, chunk_bytes};
              end
              state <= ST_R_REQ;
            end else begin
              chunk_beat_cnt <= chunk_beat_cnt + 9'd1;
              shift_data     <= '0;
              state          <= rsp_has_payload ? ST_R_RECV : ST_R_BEAT;
            end
          end
        end

        default: state <= ST_IDLE;
      endcase
    end
  end

endmodule
