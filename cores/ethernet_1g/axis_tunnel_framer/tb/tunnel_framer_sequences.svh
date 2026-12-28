`ifndef TUNNEL_FRAMER_SEQUENCES_SVH
`define TUNNEL_FRAMER_SEQUENCES_SVH

class tunnel_framer_base_seq extends uvm_sequence #(axis_seq_item);
  `uvm_object_utils(tunnel_framer_base_seq)

  tunnel_framer_scoreboard scb;

  function new(string name = "tunnel_framer_base_seq");
    super.new(name);
  endfunction

  function void build_hdr(
    output byte unsigned hdr[],
    input  byte unsigned opcode,
    input  byte unsigned tag,
    input  byte unsigned attr,
    input  byte unsigned status,
    input  logic [15:0]  byte_len,
    input  logic [63:0]  addr
  );
    hdr = new[16];
    hdr[0]  = opcode;
    hdr[1]  = tag;
    hdr[2]  = attr;
    hdr[3]  = status;
    hdr[4]  = byte_len[7:0];
    hdr[5]  = byte_len[15:8];
    hdr[6]  = 8'h00;
    hdr[7]  = 8'h00;
    for (int i = 0; i < 8; i++) begin
      hdr[8 + i] = addr[(i*8) +: 8];
    end
  endfunction

  task send_eth_frame(byte unsigned frame_bytes[]);
    for (int i = 0; i < frame_bytes.size(); i++) begin
      axis_seq_item tr = axis_seq_item::type_id::create("eth_tx_beat");
      start_item(tr);
      tr.tdata       = '0;
      tr.tdata[7:0]  = frame_bytes[i];
      tr.tkeep       = '1;
      tr.tstrb       = '1;
      tr.tlast       = (i == frame_bytes.size() - 1);
      tr.tuser       = '0;
      tr.idle_cycles = 0;
      finish_item(tr);
    end
  endtask
endclass

// Continuous reactive slave sequence (mirrors axis_slave_reactive_seq)
class tunnel_framer_slave_reactive_seq extends tunnel_framer_base_seq;
  `uvm_object_utils(tunnel_framer_slave_reactive_seq)

  int unsigned max_ready_delay = 2;

  function new(string name = "tunnel_framer_slave_reactive_seq");
    super.new(name);
  endfunction

  virtual task body();
    axis_seq_item rsp_item;
    forever begin
      rsp_item = axis_seq_item::type_id::create("rsp_item");
      start_item(rsp_item);
      if (!rsp_item.randomize() with {
        idle_cycles inside {[0:max_ready_delay]};
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize slave response item")
      end
      finish_item(rsp_item);
    end
  endtask
endclass

class tunnel_framer_status_seq extends tunnel_framer_base_seq;
  `uvm_object_utils(tunnel_framer_status_seq)

  function new(string name = "tunnel_framer_status_seq");
    super.new(name);
  endfunction

  virtual task body();
    byte unsigned req_pkt[];
    byte unsigned exp_pkt[];

    // 1. Normal STATUS_REQ (0x03) -> STATUS_RESP (0x83, Status=OK)
    build_hdr(req_pkt, TUNNEL_OP_STATUS_REQ, 8'h11, 8'h00, 8'h00, 16'd0, 64'h0000_0000_8000_0000);
    build_hdr(exp_pkt, TUNNEL_OP_STATUS_RESP, 8'h11, 8'h00, TUNNEL_STS_OK, 16'd0, 64'h0000_0000_8000_0000);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);

    // 2. DFT synthetic error status echo via attr[7:4] = 0x2 (BUS_ERR)
    build_hdr(req_pkt, TUNNEL_OP_STATUS_REQ, 8'h22, 8'h20, 8'h00, 16'd0, 64'hCAFE_BABE_0000_1234);
    build_hdr(exp_pkt, TUNNEL_OP_STATUS_RESP, 8'h22, 8'h20, TUNNEL_STS_BUS_ERR, 16'd0, 64'hCAFE_BABE_0000_1234);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);

    // 3. Oversized WRITE_REQ (byte_len = 2000 > MAX_PAYLOAD_BYTES) -> INVALID_REQ (0x03)
    build_hdr(req_pkt, TUNNEL_OP_WRITE_REQ, 8'h33, 8'h00, 8'h00, 16'd2000, 64'h0000_0000_8000_0100);
    build_hdr(exp_pkt, TUNNEL_OP_WRITE_RESP, 8'h33, 8'h00, TUNNEL_STS_INVALID_REQ, 16'd0, 64'h0000_0000_8000_0100);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);

    // 4. Unknown opcode (0x55) -> STATUS_RESP with INVALID_REQ
    build_hdr(req_pkt, 8'h55, 8'h44, 8'h00, 8'h00, 16'd0, 64'h0);
    build_hdr(exp_pkt, TUNNEL_OP_STATUS_RESP, 8'h44, 8'h00, TUNNEL_STS_INVALID_REQ, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);
  endtask
endclass

class tunnel_framer_master_seq extends tunnel_framer_base_seq;
  `uvm_object_utils(tunnel_framer_master_seq)

  function new(string name = "tunnel_framer_master_seq");
    super.new(name);
  endfunction

  virtual task body();
    byte unsigned hdr[];
    byte unsigned wr_pkt[];
    byte unsigned exp_wr_resp[];
    byte unsigned rd_pkt[];
    byte unsigned exp_rd_hdr[];
    byte unsigned exp_rd_resp[];

    // 1. Send 8-byte WRITE_REQ; tb_top loopback responder replies with WRITE_RESP (OK)
    build_hdr(hdr, TUNNEL_OP_WRITE_REQ, 8'hA1, 8'h06, 8'h00, 16'd8, 64'h0000_0000_8000_1000);
    wr_pkt = new[24];
    for (int i = 0; i < 16; i++) wr_pkt[i] = hdr[i];
    for (int i = 0; i < 8; i++)  wr_pkt[16 + i] = 8'h10 + i[7:0];

    build_hdr(exp_wr_resp, TUNNEL_OP_WRITE_RESP, 8'hA1, 8'h00, TUNNEL_STS_OK, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_wr_resp);
    send_eth_frame(wr_pkt);

    // 2. Send 8-byte READ_REQ; tb_top loopback responder replies with READ_RESP + 8 bytes
    build_hdr(rd_pkt, TUNNEL_OP_READ_REQ, 8'hA2, 8'h06, 8'h00, 16'd8, 64'h0000_0000_8000_1000);
    build_hdr(exp_rd_hdr, TUNNEL_OP_READ_RESP, 8'hA2, 8'h00, TUNNEL_STS_OK, 16'd8, 64'h0);
    exp_rd_resp = new[24];
    for (int i = 0; i < 16; i++) exp_rd_resp[i] = exp_rd_hdr[i];
    for (int i = 0; i < 8; i++)  exp_rd_resp[16 + i] = 8'h10 + i[7:0];
    scb.expect_eth_pkt(exp_rd_resp);
    send_eth_frame(rd_pkt);
  endtask
endclass

class tunnel_framer_slave_seq extends tunnel_framer_base_seq;
  `uvm_object_utils(tunnel_framer_slave_seq)

  function new(string name = "tunnel_framer_slave_seq");
    super.new(name);
  endfunction

  virtual task body();
    byte unsigned exp_req_hdr[];
    byte unsigned exp_req_pkt[];
    byte unsigned rsp_hdr[];
    byte unsigned rsp_pkt[];

    // tb_top triggers Slave WRITE_REQ (tag=0xB1, 4 bytes @ 0x0000_2000) -> verify m_axis_eth output
    build_hdr(exp_req_hdr, TUNNEL_OP_WRITE_REQ, 8'hB1, 8'h04, 8'h00, 16'd4, 64'h0000_0000_0000_2000);
    exp_req_pkt = new[20];
    for (int i = 0; i < 16; i++) exp_req_pkt[i] = exp_req_hdr[i];
    for (int i = 0; i < 4; i++)  exp_req_pkt[16 + i] = 8'hC0 + i[7:0];
    scb.expect_eth_pkt(exp_req_pkt);

    // Wait for the Slave WRITE_REQ packet to finish transmitting before sending READ_RESP
    scb.wait_for_expected();

    build_hdr(rsp_hdr, TUNNEL_OP_READ_RESP, 8'hB2, 8'h00, TUNNEL_STS_OK, 16'd4, 64'h0);
    rsp_pkt = new[20];
    for (int i = 0; i < 16; i++) rsp_pkt[i] = rsp_hdr[i];
    for (int i = 0; i < 4; i++)  rsp_pkt[16 + i] = 8'hD0 + i[7:0];
    send_eth_frame(rsp_pkt);
  endtask
endclass

`endif
