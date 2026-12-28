`timescale 1ns/1ps

module axis_axi4_master #(
  parameter int          M_AXI_ADDR_WIDTH = 64,
  parameter int          M_AXI_DATA_WIDTH = 64,
  parameter int          M_AXI_ID_WIDTH   = 4,
  parameter logic [63:0] M_ADDR_BASE      = 64'h0000_0000_0000_0000,
  parameter logic [63:0] M_ADDR_SIZE      = 64'h0000_0000_0000_0000
) (
  input  logic                            aclk,
  input  logic                            aresetn,

  input  logic [7:0]                      s_cmd_opcode,
  input  logic [7:0]                      s_cmd_tag,
  input  logic [7:0]                      s_cmd_attr,
  input  logic [15:0]                     s_cmd_byte_len,
  input  logic [63:0]                     s_cmd_addr,
  input  logic                            s_cmd_valid,
  output logic                            s_cmd_ready,

  input  logic [7:0]                      s_wdata_tdata,
  input  logic                            s_wdata_tvalid,
  output logic                            s_wdata_tready,
  input  logic                            s_wdata_tlast,

  output logic [7:0]                      m_resp_tag,
  output logic [7:0]                      m_resp_status,
  output logic [15:0]                     m_resp_byte_len,
  output logic                            m_resp_is_read,
  output logic                            m_resp_valid,
  input  logic                            m_resp_ready,

  output logic [7:0]                      m_rdata_tdata,
  output logic                            m_rdata_tvalid,
  input  logic                            m_rdata_tready,
  output logic                            m_rdata_tlast,

  output logic [M_AXI_ID_WIDTH-1:0]       m_axi_awid,
  output logic [M_AXI_ADDR_WIDTH-1:0]     m_axi_awaddr,
  output logic [7:0]                      m_axi_awlen,
  output logic [2:0]                      m_axi_awsize,
  output logic [1:0]                      m_axi_awburst,
  output logic [3:0]                      m_axi_awcache,
  output logic [2:0]                      m_axi_awprot,
  output logic                            m_axi_awvalid,
  input  logic                            m_axi_awready,

  output logic [M_AXI_DATA_WIDTH-1:0]     m_axi_wdata,
  output logic [(M_AXI_DATA_WIDTH/8)-1:0] m_axi_wstrb,
  output logic                            m_axi_wlast,
  output logic                            m_axi_wvalid,
  input  logic                            m_axi_wready,

  input  logic [M_AXI_ID_WIDTH-1:0]       m_axi_bid,
  input  logic [1:0]                      m_axi_bresp,
  input  logic                            m_axi_bvalid,
  output logic                            m_axi_bready,

  output logic [M_AXI_ID_WIDTH-1:0]       m_axi_arid,
  output logic [M_AXI_ADDR_WIDTH-1:0]     m_axi_araddr,
  output logic [7:0]                      m_axi_arlen,
  output logic [2:0]                      m_axi_arsize,
  output logic [1:0]                      m_axi_arburst,
  output logic [3:0]                      m_axi_arcache,
  output logic [2:0]                      m_axi_arprot,
  output logic                            m_axi_arvalid,
  input  logic                            m_axi_arready,

  input  logic [M_AXI_ID_WIDTH-1:0]       m_axi_rid,
  input  logic [M_AXI_DATA_WIDTH-1:0]     m_axi_rdata,
  input  logic [1:0]                      m_axi_rresp,
  input  logic                            m_axi_rlast,
  input  logic                            m_axi_rvalid,
  output logic                            m_axi_rready
);
  import axis_tunnel_pkg::*;

  localparam int DATA_BYTES = M_AXI_DATA_WIDTH / 8;
  localparam int LANE_BITS  = (DATA_BYTES > 1) ? $clog2(DATA_BYTES) : 1;
  localparam logic [2:0] MAX_SIZE = $clog2(DATA_BYTES);

  typedef enum logic [3:0] {
    ST_IDLE     = 4'd0,
    ST_AW       = 4'd1,
    ST_W_PACK   = 4'd2,
    ST_W_BEAT   = 4'd3,
    ST_B        = 4'd4,
    ST_AR       = 4'd5,
    ST_R_BEAT   = 4'd6,
    ST_DRAIN_W  = 4'd7,
    ST_RESP     = 4'd8,
    ST_R_UNPACK = 4'd9
  } state_e;

  state_e                      state;
  logic [7:0]                  cmd_tag;
  logic [7:0]                  cmd_attr;
  logic [15:0]                 cmd_byte_len;
  logic [63:0]                 cmd_addr;
  logic                        cmd_is_read;
  logic [7:0]                  resp_status;

  logic [7:0]                  burst_len;
  logic [7:0]                  beat_cnt;
  logic [15:0]                 byte_rem;
  logic [LANE_BITS-1:0]        lane_idx;
  logic [M_AXI_DATA_WIDTH-1:0] shift_data;
  logic [DATA_BYTES-1:0]       shift_strb;
  logic                        axi_err_seen;

  // Read burst buffer (stores up to 256 AXI beats so header status is known before payload TX)
  logic [M_AXI_DATA_WIDTH-1:0] rbuf [0:255];

  function automatic bit addr_in_range(logic [63:0] base_a, logic [15:0] blen);
    logic [63:0] end_a;
    if (M_ADDR_SIZE == 64'd0) return 1'b1;
    end_a = base_a + {48'd0, blen} - 64'd1;
    return (base_a >= M_ADDR_BASE) && (end_a <= (M_ADDR_BASE + M_ADDR_SIZE - 64'd1));
  endfunction

  function automatic logic [7:0] calc_awlen(logic [63:0] addr_in, logic [15:0] blen, bit is_fixed);
    int unsigned start_off;
    int unsigned total_span;
    int unsigned num_beats;
    if (is_fixed) begin
      num_beats = (int'(blen) + DATA_BYTES - 1) / DATA_BYTES;
    end else begin
      start_off  = int'(addr_in) % DATA_BYTES;
      total_span = start_off + int'(blen);
      num_beats  = (total_span + DATA_BYTES - 1) / DATA_BYTES;
    end
    return (num_beats > 0) ? 8'(num_beats - 1) : 8'd0;
  endfunction

  always_comb begin
    s_cmd_ready     = (state == ST_IDLE);
    s_wdata_tready  = (state == ST_W_PACK) || (state == ST_DRAIN_W);

    m_resp_tag      = cmd_tag;
    m_resp_status   = resp_status;
    m_resp_byte_len = cmd_byte_len;
    m_resp_is_read  = cmd_is_read;
    m_resp_valid    = (state == ST_RESP);

    m_rdata_tdata   = rbuf[beat_cnt][(lane_idx * 8) +: 8];
    m_rdata_tvalid  = (state == ST_R_UNPACK);
    m_rdata_tlast   = (state == ST_R_UNPACK) && (byte_rem == 16'd1);

    m_axi_awid      = '0;
    m_axi_awaddr    = cmd_addr[M_AXI_ADDR_WIDTH-1:0];
    m_axi_awlen     = burst_len;
    m_axi_awsize    = MAX_SIZE;
    m_axi_awburst   = cmd_attr[0] ? 2'b00 : 2'b01;
    m_axi_awcache   = 4'b0011;
    m_axi_awprot    = 3'b000;
    m_axi_awvalid   = (state == ST_AW);

    m_axi_wdata     = shift_data;
    m_axi_wstrb     = shift_strb;
    m_axi_wlast     = (beat_cnt == burst_len);
    m_axi_wvalid    = (state == ST_W_BEAT);

    m_axi_bready    = (state == ST_B);

    m_axi_arid      = '0;
    m_axi_araddr    = cmd_addr[M_AXI_ADDR_WIDTH-1:0];
    m_axi_arlen     = burst_len;
    m_axi_arsize    = MAX_SIZE;
    m_axi_arburst   = cmd_attr[0] ? 2'b00 : 2'b01;
    m_axi_arcache   = 4'b0011;
    m_axi_arprot    = 3'b000;
    m_axi_arvalid   = (state == ST_AR);

    m_axi_rready    = (state == ST_R_BEAT);
  end

  always_ff @(posedge aclk) begin
    if (!aresetn) begin
      state        <= ST_IDLE;
      cmd_tag      <= 8'h00;
      cmd_attr     <= 8'h00;
      cmd_byte_len <= 16'd0;
      cmd_addr     <= 64'd0;
      cmd_is_read  <= 1'b0;
      resp_status  <= TUNNEL_STS_OK;
      burst_len    <= 8'd0;
      beat_cnt     <= 8'd0;
      byte_rem     <= 16'd0;
      lane_idx     <= '0;
      shift_data   <= '0;
      shift_strb   <= '0;
      axi_err_seen <= 1'b0;
    end else begin
      case (state)
        ST_IDLE: begin
          if (s_cmd_valid && s_cmd_ready) begin
            bit is_rd;
            is_rd        = (s_cmd_opcode == TUNNEL_OP_READ_REQ);
            cmd_tag      <= s_cmd_tag;
            cmd_attr     <= s_cmd_attr;
            cmd_byte_len <= s_cmd_byte_len;
            cmd_addr     <= s_cmd_addr;
            cmd_is_read  <= is_rd;
            byte_rem     <= s_cmd_byte_len;
            beat_cnt     <= 8'd0;
            axi_err_seen <= 1'b0;
            lane_idx     <= (DATA_BYTES > 1) ? s_cmd_addr[LANE_BITS-1:0] : 1'b0;
            shift_data   <= '0;
            shift_strb   <= '0;

            if (!addr_in_range(s_cmd_addr, s_cmd_byte_len)) begin
              resp_status <= TUNNEL_STS_ACCESS_ERR;
              state       <= is_rd ? ST_RESP : ST_DRAIN_W;
            end else begin
              resp_status <= TUNNEL_STS_OK;
              burst_len   <= calc_awlen(s_cmd_addr, s_cmd_byte_len, s_cmd_attr[0]);
              state       <= is_rd ? ST_AR : ST_AW;
            end
          end
        end

        ST_AW: begin
          if (m_axi_awvalid && m_axi_awready) begin
            shift_data <= '0;
            shift_strb <= '0;
            state      <= ST_W_PACK;
          end
        end

        ST_W_PACK: begin
          if (s_wdata_tvalid && s_wdata_tready) begin
            shift_data[(lane_idx * 8) +: 8] <= s_wdata_tdata;
            shift_strb[lane_idx]            <= 1'b1;
            byte_rem                        <= byte_rem - 16'd1;

            if ((byte_rem == 16'd1) || (lane_idx == LANE_BITS'(DATA_BYTES - 1)) || s_wdata_tlast) begin
              state <= ST_W_BEAT;
            end else begin
              lane_idx <= lane_idx + 1'b1;
            end
          end
        end

        ST_W_BEAT: begin
          if (m_axi_wvalid && m_axi_wready) begin
            shift_data <= '0;
            shift_strb <= '0;
            lane_idx   <= cmd_attr[0] ? ((DATA_BYTES > 1) ? cmd_addr[LANE_BITS-1:0] : 1'b0) : '0;
            if (beat_cnt == burst_len) begin
              state <= ST_B;
            end else begin
              beat_cnt <= beat_cnt + 8'd1;
              state    <= ST_W_PACK;
            end
          end
        end

        ST_B: begin
          if (m_axi_bvalid && m_axi_bready) begin
            resp_status <= (m_axi_bresp != 2'b00) ? TUNNEL_STS_BUS_ERR : TUNNEL_STS_OK;
            state       <= ST_RESP;
          end
        end

        ST_AR: begin
          if (m_axi_arvalid && m_axi_arready) begin
            beat_cnt <= 8'd0;
            state    <= ST_R_BEAT;
          end
        end

        ST_R_BEAT: begin
          if (m_axi_rvalid && m_axi_rready) begin
            bit err_now;
            err_now        = axi_err_seen || (m_axi_rresp != 2'b00);
            rbuf[beat_cnt] <= m_axi_rdata;
            axi_err_seen   <= err_now;
            if (beat_cnt == burst_len || m_axi_rlast) begin
              resp_status <= err_now ? TUNNEL_STS_BUS_ERR : TUNNEL_STS_OK;
              beat_cnt    <= 8'd0;
              lane_idx    <= (DATA_BYTES > 1) ? cmd_addr[LANE_BITS-1:0] : 1'b0;
              state       <= ST_RESP;
            end else begin
              beat_cnt <= beat_cnt + 8'd1;
            end
          end
        end

        ST_DRAIN_W: begin
          if (s_wdata_tvalid && s_wdata_tready && s_wdata_tlast) begin
            state <= ST_RESP;
          end
        end

        ST_RESP: begin
          if (m_resp_valid && m_resp_ready) begin
            if (cmd_is_read && resp_status == TUNNEL_STS_OK) begin
              state <= ST_R_UNPACK;
            end else begin
              state <= ST_IDLE;
            end
          end
        end

        ST_R_UNPACK: begin
          if (m_rdata_tvalid && m_rdata_tready) begin
            byte_rem <= byte_rem - 16'd1;
            if (byte_rem == 16'd1) begin
              state <= ST_IDLE;
            end else if (lane_idx == LANE_BITS'(DATA_BYTES - 1)) begin
              lane_idx <= cmd_attr[0] ? ((DATA_BYTES > 1) ? cmd_addr[LANE_BITS-1:0] : 1'b0) : '0;
              beat_cnt <= beat_cnt + 8'd1;
            end else begin
              lane_idx <= lane_idx + 1'b1;
            end
          end
        end

        default: state <= ST_IDLE;
      endcase
    end
  end

endmodule
