`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axis_pkg::*;
  import axis_tunnel_pkg::*;
  import tunnel_framer_tb_pkg::*;

  logic aclk    = 1'b0;
  logic aresetn = 1'b0;

  always #4ns aclk = ~aclk; // 125 MHz

  initial begin
    aresetn = 1'b0;
    repeat (10) @(posedge aclk);
    aresetn = 1'b1;
  end

  axis_if #(.INST_NAME("s_axis_eth"), .TDATA_WIDTH(8), .TUSER_WIDTH(1)) s_eth_if (.aclk(aclk), .aresetn(aresetn));
  axis_if #(.INST_NAME("m_axis_eth"), .TDATA_WIDTH(8), .TUSER_WIDTH(1)) m_eth_if (.aclk(aclk), .aresetn(aresetn));

  // Master adapter behavioral responder signals
  logic [7:0]  m_cmd_opcode, m_cmd_tag, m_cmd_attr;
  logic [15:0] m_cmd_byte_len;
  logic [63:0] m_cmd_addr;
  logic        m_cmd_valid, m_cmd_ready;
  logic [7:0]  m_wdata_tdata;
  logic        m_wdata_tvalid, m_wdata_tready, m_wdata_tlast;

  logic [7:0]  s_resp_tag, s_resp_status;
  logic [15:0] s_resp_byte_len;
  logic        s_resp_is_read, s_resp_valid, s_resp_ready;
  logic [7:0]  s_rdata_tdata;
  logic        s_rdata_tvalid, s_rdata_tready, s_rdata_tlast;

  // Slave adapter behavioral stimulus/monitor signals
  logic [7:0]  s_req_opcode, s_req_tag, s_req_attr;
  logic [15:0] s_req_byte_len;
  logic [63:0] s_req_addr;
  logic        s_req_valid, s_req_ready;
  logic [7:0]  s_wdata_tdata;
  logic        s_wdata_tvalid, s_wdata_tready, s_wdata_tlast;

  logic [7:0]  m_rsp_opcode, m_rsp_tag, m_rsp_attr, m_rsp_status;
  logic [15:0] m_rsp_byte_len;
  logic [63:0] m_rsp_addr;
  logic        m_rsp_valid, m_rsp_ready;
  logic [7:0]  m_rdata_tdata;
  logic        m_rdata_tvalid, m_rdata_tready, m_rdata_tlast;

  axis_tunnel_framer #(
    .ENABLE_MASTER     (1'b1),
    .ENABLE_SLAVE      (1'b1),
    .MAX_PAYLOAD_BYTES (1472)
  ) u_dut (
    .aclk              (aclk),
    .aresetn           (aresetn),
    .s_axis_eth_tdata  (s_eth_if.tdata),
    .s_axis_eth_tvalid (s_eth_if.tvalid),
    .s_axis_eth_tready (s_eth_if.tready),
    .s_axis_eth_tlast  (s_eth_if.tlast),
    .s_axis_eth_tuser  (s_eth_if.tuser),
    .m_axis_eth_tdata  (m_eth_if.tdata),
    .m_axis_eth_tvalid (m_eth_if.tvalid),
    .m_axis_eth_tready (m_eth_if.tready),
    .m_axis_eth_tlast  (m_eth_if.tlast),
    .m_axis_eth_tuser  (m_eth_if.tuser),
    .m_cmd_opcode      (m_cmd_opcode),
    .m_cmd_tag         (m_cmd_tag),
    .m_cmd_attr        (m_cmd_attr),
    .m_cmd_byte_len    (m_cmd_byte_len),
    .m_cmd_addr        (m_cmd_addr),
    .m_cmd_valid       (m_cmd_valid),
    .m_cmd_ready       (m_cmd_ready),
    .m_wdata_tdata     (m_wdata_tdata),
    .m_wdata_tvalid    (m_wdata_tvalid),
    .m_wdata_tready    (m_wdata_tready),
    .m_wdata_tlast     (m_wdata_tlast),
    .s_resp_tag        (s_resp_tag),
    .s_resp_status     (s_resp_status),
    .s_resp_byte_len   (s_resp_byte_len),
    .s_resp_is_read    (s_resp_is_read),
    .s_resp_valid      (s_resp_valid),
    .s_resp_ready      (s_resp_ready),
    .s_rdata_tdata     (s_rdata_tdata),
    .s_rdata_tvalid    (s_rdata_tvalid),
    .s_rdata_tready    (s_rdata_tready),
    .s_rdata_tlast     (s_rdata_tlast),
    .s_req_opcode      (s_req_opcode),
    .s_req_tag         (s_req_tag),
    .s_req_attr        (s_req_attr),
    .s_req_byte_len    (s_req_byte_len),
    .s_req_addr        (s_req_addr),
    .s_req_valid       (s_req_valid),
    .s_req_ready       (s_req_ready),
    .s_wdata_tdata     (s_wdata_tdata),
    .s_wdata_tvalid    (s_wdata_tvalid),
    .s_wdata_tready    (s_wdata_tready),
    .s_wdata_tlast     (s_wdata_tlast),
    .m_rsp_opcode      (m_rsp_opcode),
    .m_rsp_tag         (m_rsp_tag),
    .m_rsp_attr        (m_rsp_attr),
    .m_rsp_status      (m_rsp_status),
    .m_rsp_byte_len    (m_rsp_byte_len),
    .m_rsp_addr        (m_rsp_addr),
    .m_rsp_valid       (m_rsp_valid),
    .m_rsp_ready       (m_rsp_ready),
    .m_rdata_tdata     (m_rdata_tdata),
    .m_rdata_tvalid    (m_rdata_tvalid),
    .m_rdata_tready    (m_rdata_tready),
    .m_rdata_tlast     (m_rdata_tlast)
  );

  // Behavioral Master-adapter loopback buffer (stores write bytes & returns them on read)
  byte unsigned loop_buf [0:63];
  initial begin
    m_cmd_ready    = 1'b0;
    m_wdata_tready = 1'b0;
    s_resp_valid   = 1'b0;
    s_rdata_tvalid = 1'b0;
    s_rdata_tlast  = 1'b0;
    wait (aresetn === 1'b1);
    repeat (10) @(posedge aclk);
    forever begin
      logic [7:0]  op, tag;
      logic [15:0] len;
      m_cmd_ready <= 1'b1;
      do @(posedge aclk); while (!(aresetn && m_cmd_valid && m_cmd_ready));
      op  = m_cmd_opcode;
      tag = m_cmd_tag;
      len = m_cmd_byte_len;
      m_cmd_ready <= 1'b0;

      if (op == TUNNEL_OP_WRITE_REQ) begin
        m_wdata_tready <= 1'b1;
        for (int i = 0; i < len; i++) begin
          do @(posedge aclk); while (!(aresetn && m_wdata_tvalid && m_wdata_tready));
          loop_buf[i] = m_wdata_tdata;
        end
        m_wdata_tready <= 1'b0;
      end

      s_resp_tag      <= tag;
      s_resp_status   <= TUNNEL_STS_OK;
      s_resp_byte_len <= len;
      s_resp_is_read  <= (op == TUNNEL_OP_READ_REQ);
      s_resp_valid    <= 1'b1;
      do @(posedge aclk); while (!(aresetn && s_resp_valid && s_resp_ready));
      s_resp_valid <= 1'b0;

      if (op == TUNNEL_OP_READ_REQ) begin
        for (int i = 0; i < len; i++) begin
          s_rdata_tdata  <= loop_buf[i];
          s_rdata_tlast  <= (i == len - 1);
          s_rdata_tvalid <= 1'b1;
          do @(posedge aclk); while (!(aresetn && s_rdata_tvalid && s_rdata_tready));
        end
        s_rdata_tvalid <= 1'b0;
        s_rdata_tlast  <= 1'b0;
      end
    end
  end

  // Behavioral Slave-adapter stimulus & response checker for tunnel_framer_slave_test
  initial begin
    string testname;
    s_req_valid    = 1'b0;
    s_wdata_tvalid = 1'b0;
    s_wdata_tlast  = 1'b0;
    m_rsp_ready    = 1'b1;
    m_rdata_tready = 1'b1;
    wait (aresetn === 1'b1);
    if ($value$plusargs("UVM_TESTNAME=%s", testname) && testname == "tunnel_framer_slave_test") begin
      s_req_opcode   <= TUNNEL_OP_WRITE_REQ;
      s_req_tag      <= 8'hB1;
      s_req_attr     <= 8'h04;
      s_req_byte_len <= 16'd4;
      s_req_addr     <= 64'h0000_0000_0000_2000;
      s_req_valid    <= 1'b1;
      do @(posedge aclk); while (!(aresetn && s_req_valid && s_req_ready));
      s_req_valid <= 1'b0;

      for (int i = 0; i < 4; i++) begin
        s_wdata_tdata  <= 8'hC0 + i[7:0];
        s_wdata_tlast  <= (i == 3);
        s_wdata_tvalid <= 1'b1;
        do @(posedge aclk); while (!(aresetn && s_wdata_tvalid && s_wdata_tready));
      end
      s_wdata_tvalid <= 1'b0;
      s_wdata_tlast  <= 1'b0;

      // Verify incoming READ_RESP (tag=0xB2, 4 bytes 0xD0..0xD3)
      do @(posedge aclk); while (!(aresetn && m_rsp_valid && m_rsp_ready));
      if (m_rsp_tag !== 8'hB2 || m_rsp_status !== TUNNEL_STS_OK || m_rsp_byte_len !== 16'd4) begin
        `uvm_error("SLV_RSP", $sformatf("Bad m_rsp header: tag=0x%02h status=0x%02h len=%0d",
                   m_rsp_tag, m_rsp_status, m_rsp_byte_len))
      end
      for (int i = 0; i < 4; i++) begin
        do @(posedge aclk); while (!(aresetn && m_rdata_tvalid && m_rdata_tready));
        if (m_rdata_tdata !== (8'hD0 + i[7:0])) begin
          `uvm_error("SLV_RDATA", $sformatf("Slave rdata[%0d] exp=0x%02h got=0x%02h",
                     i, 8'hD0 + i[7:0], m_rdata_tdata))
        end
      end
      uvm_event_pool::get_global("slave_rx_done").trigger();
    end
  end

  initial begin
    run_test();
  end
endmodule
