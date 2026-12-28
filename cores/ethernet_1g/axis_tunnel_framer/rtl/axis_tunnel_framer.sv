`timescale 1ns/1ps

module axis_tunnel_framer #(
  parameter bit ENABLE_MASTER     = 1'b1,
  parameter bit ENABLE_SLAVE      = 1'b1,
  parameter int MAX_PAYLOAD_BYTES = 1472
) (
  input  logic        aclk,
  input  logic        aresetn,

  // Ethernet Tunnel AXI4-Stream Interface (8-bit, connects to axis_sgmii_bridge)
  input  logic [7:0]  s_axis_eth_tdata,
  input  logic        s_axis_eth_tvalid,
  output logic        s_axis_eth_tready,
  input  logic        s_axis_eth_tlast,
  input  logic        s_axis_eth_tuser,

  output logic [7:0]  m_axis_eth_tdata,
  output logic        m_axis_eth_tvalid,
  input  logic        m_axis_eth_tready,
  output logic        m_axis_eth_tlast,
  output logic        m_axis_eth_tuser,

  // Bus Master Adapter Interface (Host Request -> FPGA Bus Master)
  output logic [7:0]  m_cmd_opcode,
  output logic [7:0]  m_cmd_tag,
  output logic [7:0]  m_cmd_attr,
  output logic [15:0] m_cmd_byte_len,
  output logic [63:0] m_cmd_addr,
  output logic        m_cmd_valid,
  input  logic        m_cmd_ready,

  output logic [7:0]  m_wdata_tdata,
  output logic        m_wdata_tvalid,
  input  logic        m_wdata_tready,
  output logic        m_wdata_tlast,

  input  logic [7:0]  s_resp_tag,
  input  logic [7:0]  s_resp_status,
  input  logic [15:0] s_resp_byte_len,
  input  logic        s_resp_is_read,
  input  logic        s_resp_valid,
  output logic        s_resp_ready,

  input  logic [7:0]  s_rdata_tdata,
  input  logic        s_rdata_tvalid,
  output logic        s_rdata_tready,
  input  logic        s_rdata_tlast,

  // Bus Slave Adapter Interface (FPGA Bus Slave -> Host Request)
  input  logic [7:0]  s_req_opcode,
  input  logic [7:0]  s_req_tag,
  input  logic [7:0]  s_req_attr,
  input  logic [15:0] s_req_byte_len,
  input  logic [63:0] s_req_addr,
  input  logic        s_req_valid,
  output logic        s_req_ready,

  input  logic [7:0]  s_wdata_tdata,
  input  logic        s_wdata_tvalid,
  output logic        s_wdata_tready,
  input  logic        s_wdata_tlast,

  output logic [7:0]  m_rsp_opcode,
  output logic [7:0]  m_rsp_tag,
  output logic [7:0]  m_rsp_attr,
  output logic [7:0]  m_rsp_status,
  output logic [15:0] m_rsp_byte_len,
  output logic [63:0] m_rsp_addr,
  output logic        m_rsp_valid,
  input  logic        m_rsp_ready,

  output logic [7:0]  m_rdata_tdata,
  output logic        m_rdata_tvalid,
  input  logic        m_rdata_tready,
  output logic        m_rdata_tlast
);
  import axis_tunnel_pkg::*;

  typedef enum logic [2:0] {
    RX_HDR    = 3'd0,
    RX_CMD_HS = 3'd1,
    RX_WDATA  = 3'd2,
    RX_RSP_HS = 3'd3,
    RX_RDATA  = 3'd4,
    RX_DRAIN  = 3'd5
  } rx_state_e;

  rx_state_e   rx_state;
  logic [3:0]  rx_hdr_idx;
  logic [7:0]  rx_hdr [0:15];
  logic [15:0] rx_byte_cnt;

  logic        int_tx_valid;
  logic        int_tx_ready;
  logic [7:0]  int_tx_opcode;
  logic [7:0]  int_tx_tag;
  logic [7:0]  int_tx_attr;
  logic [7:0]  int_tx_status;
  logic [15:0] int_tx_byte_len;
  logic [63:0] int_tx_addr;

  wire [7:0]  rx_opcode   = rx_hdr[0];
  wire [7:0]  rx_tag      = rx_hdr[1];
  wire [7:0]  rx_attr     = rx_hdr[2];
  wire [7:0]  rx_status   = rx_hdr[3];
  wire [15:0] rx_byte_len = {rx_hdr[5], rx_hdr[4]};
  wire [63:0] rx_addr     = {rx_hdr[15], rx_hdr[14], rx_hdr[13], rx_hdr[12],
                             rx_hdr[11], rx_hdr[10], rx_hdr[9],  rx_hdr[8]};

  always_comb begin
    s_axis_eth_tready = 1'b0;
    m_cmd_valid       = 1'b0;
    m_wdata_tdata     = s_axis_eth_tdata;
    m_wdata_tvalid    = 1'b0;
    m_wdata_tlast     = 1'b0;
    m_rsp_valid       = 1'b0;
    m_rdata_tdata     = s_axis_eth_tdata;
    m_rdata_tvalid    = 1'b0;
    m_rdata_tlast     = 1'b0;

    case (rx_state)
      RX_HDR:    s_axis_eth_tready = !int_tx_valid;
      RX_CMD_HS: m_cmd_valid       = 1'b1;
      RX_WDATA: begin
        s_axis_eth_tready = m_wdata_tready;
        m_wdata_tvalid    = s_axis_eth_tvalid;
        m_wdata_tlast     = (rx_byte_cnt + 16'd1 >= rx_byte_len) || s_axis_eth_tlast;
      end
      RX_RSP_HS: m_rsp_valid       = 1'b1;
      RX_RDATA: begin
        s_axis_eth_tready = m_rdata_tready;
        m_rdata_tvalid    = s_axis_eth_tvalid;
        m_rdata_tlast     = (rx_byte_cnt + 16'd1 >= rx_byte_len) || s_axis_eth_tlast;
      end
      RX_DRAIN:  s_axis_eth_tready = 1'b1;
      default:   s_axis_eth_tready = !int_tx_valid;
    endcase
  end

  assign m_cmd_opcode   = rx_opcode;
  assign m_cmd_tag      = rx_tag;
  assign m_cmd_attr     = rx_attr;
  assign m_cmd_byte_len = rx_byte_len;
  assign m_cmd_addr     = rx_addr;

  assign m_rsp_opcode   = rx_opcode;
  assign m_rsp_tag      = rx_tag;
  assign m_rsp_attr     = rx_attr;
  assign m_rsp_status   = rx_status;
  assign m_rsp_byte_len = rx_byte_len;
  assign m_rsp_addr     = rx_addr;

  always_ff @(posedge aclk) begin
    if (!aresetn) begin
      rx_state        <= RX_HDR;
      rx_hdr_idx      <= 4'd0;
      rx_byte_cnt     <= 16'd0;
      int_tx_valid    <= 1'b0;
      int_tx_opcode   <= 8'h00;
      int_tx_tag      <= 8'h00;
      int_tx_attr     <= 8'h00;
      int_tx_status   <= 8'h00;
      int_tx_byte_len <= 16'd0;
      int_tx_addr     <= 64'd0;
      for (int i = 0; i < 16; i++) rx_hdr[i] <= 8'h00;
    end else begin
      if (int_tx_valid && int_tx_ready) begin
        int_tx_valid <= 1'b0;
      end

      case (rx_state)
        RX_HDR: begin
          if (s_axis_eth_tvalid && s_axis_eth_tready) begin
            rx_hdr[rx_hdr_idx] <= s_axis_eth_tdata;
            if (rx_hdr_idx == 4'd15) begin
              logic [7:0]  op_next;
              logic [15:0] len_next;
              logic [63:0] addr_next;
              op_next     = rx_hdr[0];
              len_next    = {rx_hdr[5], rx_hdr[4]};
              addr_next   = {s_axis_eth_tdata, rx_hdr[14], rx_hdr[13], rx_hdr[12],
                             rx_hdr[11], rx_hdr[10], rx_hdr[9], rx_hdr[8]};
              rx_hdr_idx  <= 4'd0;
              rx_byte_cnt <= 16'd0;

              if (s_axis_eth_tuser) begin
                rx_state <= s_axis_eth_tlast ? RX_HDR : RX_DRAIN;
              end else if (op_next == TUNNEL_OP_STATUS_REQ) begin
                int_tx_opcode   <= TUNNEL_OP_STATUS_RESP;
                int_tx_tag      <= rx_hdr[1];
                int_tx_attr     <= rx_hdr[2];
                int_tx_status   <= {4'h0, rx_hdr[2][7:4]};
                int_tx_byte_len <= 16'd0;
                int_tx_addr     <= addr_next;
                int_tx_valid    <= 1'b1;
                rx_state        <= s_axis_eth_tlast ? RX_HDR : RX_DRAIN;
              end else if (op_next == TUNNEL_OP_WRITE_REQ || op_next == TUNNEL_OP_READ_REQ) begin
                if (!ENABLE_MASTER || len_next == 16'd0 || len_next > MAX_PAYLOAD_BYTES[15:0]) begin
                  int_tx_opcode   <= (op_next == TUNNEL_OP_WRITE_REQ) ? TUNNEL_OP_WRITE_RESP : TUNNEL_OP_READ_RESP;
                  int_tx_tag      <= rx_hdr[1];
                  int_tx_attr     <= rx_hdr[2];
                  int_tx_status   <= TUNNEL_STS_INVALID_REQ;
                  int_tx_byte_len <= 16'd0;
                  int_tx_addr     <= addr_next;
                  int_tx_valid    <= 1'b1;
                  rx_state        <= s_axis_eth_tlast ? RX_HDR : RX_DRAIN;
                end else begin
                  rx_state <= RX_CMD_HS;
                end
              end else if (op_next == TUNNEL_OP_WRITE_RESP || op_next == TUNNEL_OP_READ_RESP) begin
                if (!ENABLE_SLAVE || len_next > MAX_PAYLOAD_BYTES[15:0]) begin
                  rx_state <= s_axis_eth_tlast ? RX_HDR : RX_DRAIN;
                end else begin
                  rx_state <= RX_RSP_HS;
                end
              end else begin
                int_tx_opcode   <= TUNNEL_OP_STATUS_RESP;
                int_tx_tag      <= rx_hdr[1];
                int_tx_attr     <= rx_hdr[2];
                int_tx_status   <= TUNNEL_STS_INVALID_REQ;
                int_tx_byte_len <= 16'd0;
                int_tx_addr     <= 64'd0;
                int_tx_valid    <= 1'b1;
                rx_state        <= s_axis_eth_tlast ? RX_HDR : RX_DRAIN;
              end
            end else if (s_axis_eth_tlast) begin
              rx_hdr_idx <= 4'd0;
            end else begin
              rx_hdr_idx <= rx_hdr_idx + 4'd1;
            end
          end
        end

        RX_CMD_HS: begin
          if (m_cmd_valid && m_cmd_ready) begin
            rx_state <= (rx_opcode == TUNNEL_OP_WRITE_REQ) ? RX_WDATA : RX_HDR;
          end
        end

        RX_WDATA: begin
          if (s_axis_eth_tvalid && s_axis_eth_tready) begin
            rx_byte_cnt <= rx_byte_cnt + 16'd1;
            if (s_axis_eth_tlast) begin
              rx_state <= RX_HDR;
            end else if (rx_byte_cnt + 16'd1 >= rx_byte_len) begin
              rx_state <= RX_DRAIN;
            end
          end
        end

        RX_RSP_HS: begin
          if (m_rsp_valid && m_rsp_ready) begin
            rx_state <= (rx_opcode == TUNNEL_OP_READ_RESP && rx_byte_len > 16'd0) ? RX_RDATA : RX_HDR;
          end
        end

        RX_RDATA: begin
          if (s_axis_eth_tvalid && s_axis_eth_tready) begin
            rx_byte_cnt <= rx_byte_cnt + 16'd1;
            if (s_axis_eth_tlast) begin
              rx_state <= RX_HDR;
            end else if (rx_byte_cnt + 16'd1 >= rx_byte_len) begin
              rx_state <= RX_DRAIN;
            end
          end
        end

        RX_DRAIN: begin
          if (s_axis_eth_tvalid && s_axis_eth_tready && s_axis_eth_tlast) begin
            rx_state <= RX_HDR;
          end
        end

        default: rx_state <= RX_HDR;
      endcase
    end
  end

  typedef enum logic [1:0] {
    TX_IDLE    = 2'd0,
    TX_HDR     = 2'd1,
    TX_PAYLOAD = 2'd2
  } tx_state_e;

  tx_state_e   tx_state;
  logic [1:0]  tx_src;
  logic [3:0]  tx_hdr_idx;
  logic [7:0]  tx_hdr [0:15];
  logic [15:0] tx_pay_len;
  logic [15:0] tx_pay_cnt;

  always_comb begin
    int_tx_ready      = 1'b0;
    s_resp_ready      = 1'b0;
    s_req_ready       = 1'b0;
    s_rdata_tready    = 1'b0;
    s_wdata_tready    = 1'b0;
    m_axis_eth_tdata  = 8'h00;
    m_axis_eth_tvalid = 1'b0;
    m_axis_eth_tlast  = 1'b0;
    m_axis_eth_tuser  = 1'b0;

    case (tx_state)
      TX_IDLE: begin
        if (int_tx_valid) begin
          int_tx_ready = 1'b1;
        end else if (ENABLE_MASTER && s_resp_valid) begin
          s_resp_ready = 1'b1;
        end else if (ENABLE_SLAVE && s_req_valid) begin
          s_req_ready = 1'b1;
        end
      end

      TX_HDR: begin
        m_axis_eth_tdata  = tx_hdr[tx_hdr_idx];
        m_axis_eth_tvalid = 1'b1;
        m_axis_eth_tlast  = (tx_hdr_idx == 4'd15) && (tx_pay_len == 16'd0);
      end

      TX_PAYLOAD: begin
        if (tx_src == 2'd1) begin
          m_axis_eth_tdata  = s_rdata_tdata;
          m_axis_eth_tvalid = s_rdata_tvalid;
          s_rdata_tready    = m_axis_eth_tready;
          m_axis_eth_tlast  = (tx_pay_cnt + 16'd1 >= tx_pay_len);
        end else if (tx_src == 2'd2) begin
          m_axis_eth_tdata  = s_wdata_tdata;
          m_axis_eth_tvalid = s_wdata_tvalid;
          s_wdata_tready    = m_axis_eth_tready;
          m_axis_eth_tlast  = (tx_pay_cnt + 16'd1 >= tx_pay_len);
        end
      end

      default: ;
    endcase
  end

  always_ff @(posedge aclk) begin
    if (!aresetn) begin
      tx_state   <= TX_IDLE;
      tx_src     <= 2'd0;
      tx_hdr_idx <= 4'd0;
      tx_pay_len <= 16'd0;
      tx_pay_cnt <= 16'd0;
      for (int i = 0; i < 16; i++) tx_hdr[i] <= 8'h00;
    end else begin
      case (tx_state)
        TX_IDLE: begin
          tx_hdr_idx <= 4'd0;
          tx_pay_cnt <= 16'd0;
          if (int_tx_valid) begin
            tx_src      <= 2'd0;
            tx_pay_len  <= int_tx_byte_len;
            tx_hdr[0]   <= int_tx_opcode;
            tx_hdr[1]   <= int_tx_tag;
            tx_hdr[2]   <= int_tx_attr;
            tx_hdr[3]   <= int_tx_status;
            tx_hdr[4]   <= int_tx_byte_len[7:0];
            tx_hdr[5]   <= int_tx_byte_len[15:8];
            tx_hdr[6]   <= 8'h00;
            tx_hdr[7]   <= 8'h00;
            tx_hdr[8]   <= int_tx_addr[7:0];
            tx_hdr[9]   <= int_tx_addr[15:8];
            tx_hdr[10]  <= int_tx_addr[23:16];
            tx_hdr[11]  <= int_tx_addr[31:24];
            tx_hdr[12]  <= int_tx_addr[39:32];
            tx_hdr[13]  <= int_tx_addr[47:40];
            tx_hdr[14]  <= int_tx_addr[55:48];
            tx_hdr[15]  <= int_tx_addr[63:56];
            tx_state    <= TX_HDR;
          end else if (ENABLE_MASTER && s_resp_valid) begin
            logic [15:0] plen;
            plen        = (s_resp_is_read && s_resp_status == TUNNEL_STS_OK) ? s_resp_byte_len : 16'd0;
            tx_src      <= 2'd1;
            tx_pay_len  <= plen;
            tx_hdr[0]   <= s_resp_is_read ? TUNNEL_OP_READ_RESP : TUNNEL_OP_WRITE_RESP;
            tx_hdr[1]   <= s_resp_tag;
            tx_hdr[2]   <= 8'h00;
            tx_hdr[3]   <= s_resp_status;
            tx_hdr[4]   <= plen[7:0];
            tx_hdr[5]   <= plen[15:8];
            for (int i = 6; i < 16; i++) tx_hdr[i] <= 8'h00;
            tx_state    <= TX_HDR;
          end else if (ENABLE_SLAVE && s_req_valid) begin
            logic [15:0] plen;
            plen        = (s_req_opcode == TUNNEL_OP_WRITE_REQ) ? s_req_byte_len : 16'd0;
            tx_src      <= 2'd2;
            tx_pay_len  <= plen;
            tx_hdr[0]   <= s_req_opcode;
            tx_hdr[1]   <= s_req_tag;
            tx_hdr[2]   <= s_req_attr;
            tx_hdr[3]   <= 8'h00;
            tx_hdr[4]   <= s_req_byte_len[7:0];
            tx_hdr[5]   <= s_req_byte_len[15:8];
            tx_hdr[6]   <= 8'h00;
            tx_hdr[7]   <= 8'h00;
            tx_hdr[8]   <= s_req_addr[7:0];
            tx_hdr[9]   <= s_req_addr[15:8];
            tx_hdr[10]  <= s_req_addr[23:16];
            tx_hdr[11]  <= s_req_addr[31:24];
            tx_hdr[12]  <= s_req_addr[39:32];
            tx_hdr[13]  <= s_req_addr[47:40];
            tx_hdr[14]  <= s_req_addr[55:48];
            tx_hdr[15]  <= s_req_addr[63:56];
            tx_state    <= TX_HDR;
          end
        end

        TX_HDR: begin
          if (m_axis_eth_tvalid && m_axis_eth_tready) begin
            if (tx_hdr_idx == 4'd15) begin
              tx_hdr_idx <= 4'd0;
              tx_state   <= (tx_pay_len > 16'd0) ? TX_PAYLOAD : TX_IDLE;
            end else begin
              tx_hdr_idx <= tx_hdr_idx + 4'd1;
            end
          end
        end

        TX_PAYLOAD: begin
          if (m_axis_eth_tvalid && m_axis_eth_tready) begin
            if (tx_pay_cnt + 16'd1 >= tx_pay_len) begin
              tx_pay_cnt <= 16'd0;
              tx_state   <= TX_IDLE;
            end else begin
              tx_pay_cnt <= tx_pay_cnt + 16'd1;
            end
          end
        end

        default: tx_state <= TX_IDLE;
      endcase
    end
  end

endmodule
