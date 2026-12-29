`ifndef KCU105_SEQUENCES_SVH
`define KCU105_SEQUENCES_SVH

class kcu105_axil_base_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(kcu105_axil_base_seq)

  localparam bit [31:0] MDIO_CTRL_CONFIG   = MDIO_BASE_ADDR + 32'h00;
  localparam bit [31:0] MDIO_ADDR_OP       = MDIO_BASE_ADDR + 32'h04;
  localparam bit [31:0] MDIO_WR_DATA       = MDIO_BASE_ADDR + 32'h08;
  localparam bit [31:0] MDIO_RD_STATUS     = MDIO_BASE_ADDR + 32'h0C;
  localparam bit [31:0] MDIO_PHY_CTRL_STAT = MDIO_BASE_ADDR + 32'h10;

  function new(string name = "kcu105_axil_base_seq");
    super.new(name);
  endfunction

  task axil_write(bit [31:0] addr, bit [31:0] data);
    axil_seq_item req = axil_seq_item::type_id::create("req");
    start_item(req);
    assert(req.randomize() with { op == AXIL_WRITE; addr == local::addr; data == local::data; wstrb == 4'hF; });
    finish_item(req);
    if (req.resp != AXIL_RESP_OKAY) begin
      `uvm_error("AXIL_SEQ", $sformatf("Write 0x%08h failed with resp=%s", addr, req.resp.name()))
    end
  endtask

  task axil_read(bit [31:0] addr, output bit [31:0] data);
    axil_seq_item req = axil_seq_item::type_id::create("req");
    start_item(req);
    assert(req.randomize() with { op == AXIL_READ; addr == local::addr; });
    finish_item(req);
    data = req.data;
    if (req.resp != AXIL_RESP_OKAY) begin
      `uvm_error("AXIL_SEQ", $sformatf("Read 0x%08h failed with resp=%s", addr, req.resp.name()))
    end
  endtask

  task mdio_c22_write(bit [4:0] phy, bit [4:0] reg_adr, bit [15:0] wdata);
    bit [31:0] st;
    axil_write(MDIO_WR_DATA, {16'd0, wdata});
    axil_write(MDIO_ADDR_OP, {14'd0, 2'b01, 3'd0, phy, 3'd0, reg_adr});
    do begin
      axil_read(MDIO_RD_STATUS, st);
    end while (st[31]);
    if (st[29]) begin
      `uvm_error("MDIO_SEQ", $sformatf("MDIO C22 write NO_ACK (phy=%0d reg=%0d)", phy, reg_adr))
    end
  endtask

  task mdio_c22_read(bit [4:0] phy, bit [4:0] reg_adr, output bit [15:0] rdata);
    bit [31:0] st;
    axil_write(MDIO_ADDR_OP, {14'd0, 2'b10, 3'd0, phy, 3'd0, reg_adr});
    do begin
      axil_read(MDIO_RD_STATUS, st);
    end while (st[31]);
    if (st[29]) begin
      `uvm_error("MDIO_SEQ", $sformatf("MDIO C22 read NO_ACK (phy=%0d reg=%0d)", phy, reg_adr))
    end
    rdata = st[15:0];
  endtask
endclass

class kcu105_bringup_seq extends kcu105_axil_base_seq;
  `uvm_object_utils(kcu105_bringup_seq)

  bit enable_an = 1'b1;

  function new(string name = "kcu105_bringup_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0]   rdata32;
    bit [15:0]   rdata16;
    int unsigned polls;

    axil_write(GPIO_BASE_ADDR + 32'h00, 32'h0000_01A5);
    axil_write(MDIO_CTRL_CONFIG,   32'h8000_0004);
    axil_write(MDIO_PHY_CTRL_STAT, 32'h8000_0000);

    polls = 0;
    do begin
      axil_read(GPIO_BASE_ADDR + 32'h08, rdata32);
      polls++;
      if (polls > 500) begin
        `uvm_fatal("BRINGUP", "Timed out waiting for status[16] == eth_reset_n")
      end
    end while (rdata32[16] !== 1'b1);
    `uvm_info("BRINGUP", $sformatf("PG047 eth_reset_n asserted after %0d polls (status=0x%08h)", polls, rdata32), UVM_LOW)

    mdio_c22_write(MARVELL_PHY_ADDR, 5'd0, 16'h1140);
    mdio_c22_read (MARVELL_PHY_ADDR, 5'd0, rdata16);
    if (rdata16 !== 16'h1140) begin
      `uvm_error("BRINGUP", $sformatf("External Marvell PHY Control Reg mismatch: expected 0x1140, got 0x%04h", rdata16))
    end

    if (enable_an) begin
      mdio_c22_write(PG047_PHY_ADDR, 5'd4, 16'h0001);
      mdio_c22_write(PG047_PHY_ADDR, 5'd0, 16'h1340);
      mdio_c22_read (PG047_PHY_ADDR, 5'd0, rdata16);
    end

    axil_read(BRIDGE_BASE_ADDR + 32'h3C, rdata32);
    if (rdata32[31] !== enable_an) begin
      `uvm_error("BRINGUP", $sformatf("Bridge LINK_INFO[31] ENABLE_AN mismatch: expected %0b, got %0b", enable_an, rdata32[31]))
    end
  endtask
endclass

class kcu105_ddr4_tunnel_base_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(kcu105_ddr4_tunnel_base_seq)

  kcu105_scoreboard scb;
  bit [47:0]        host_mac   = 48'h02_00_00_00_00_02;
  bit [47:0]        fpga_mac   = 48'h02_00_00_00_00_01;
  bit [15:0]        ethertype  = 16'h88B5;
  byte unsigned     rx_seq_num = 8'd0;

  function new(string name = "kcu105_ddr4_tunnel_base_seq");
    super.new(name);
  endfunction

  function void build_eth_tunnel_frame(
    output byte unsigned frame[],
    input  bit [47:0]    dst_m,
    input  bit [47:0]    src_m,
    input  byte unsigned seq_n,
    input  byte unsigned opcode,
    input  byte unsigned tag,
    input  byte unsigned attr,
    input  byte unsigned status,
    input  logic [15:0]  byte_len,
    input  logic [63:0]  addr,
    input  byte unsigned payload[]
  );
    int unsigned tunnel_plen = 16 + payload.size();
    int unsigned pad_len     = (tunnel_plen < 42) ? (42 - tunnel_plen) : 0;
    int unsigned total_len   = 18 + tunnel_plen + pad_len;

    frame = new[total_len];
    frame[0]  = dst_m[47:40]; frame[1]  = dst_m[39:32]; frame[2]  = dst_m[31:24];
    frame[3]  = dst_m[23:16]; frame[4]  = dst_m[15:8];  frame[5]  = dst_m[7:0];
    frame[6]  = src_m[47:40]; frame[7]  = src_m[39:32]; frame[8]  = src_m[31:24];
    frame[9]  = src_m[23:16]; frame[10] = src_m[15:8];  frame[11] = src_m[7:0];
    frame[12] = ethertype[15:8];
    frame[13] = ethertype[7:0];
    frame[14] = 8'h03;
    frame[15] = seq_n;
    frame[16] = tunnel_plen[15:8];
    frame[17] = tunnel_plen[7:0];

    frame[18] = opcode;
    frame[19] = tag;
    frame[20] = attr;
    frame[21] = status;
    frame[22] = byte_len[7:0];
    frame[23] = byte_len[15:8];
    frame[24] = 8'h00;
    frame[25] = 8'h00;
    for (int i = 0; i < 8; i++) begin
      frame[26 + i] = addr[(i*8) +: 8];
    end

    for (int i = 0; i < payload.size(); i++) begin
      frame[34 + i] = payload[i];
    end
    for (int i = 0; i < pad_len; i++) begin
      frame[34 + payload.size() + i] = 8'h00;
    end
  endfunction

  task send_tunnel_cmd(
    input byte unsigned req_op,
    input byte unsigned tag,
    input byte unsigned attr,
    input logic [15:0]  byte_len,
    input logic [63:0]  addr,
    input byte unsigned wr_data[],
    input byte unsigned exp_rsp_op,
    input byte unsigned exp_status,
    input byte unsigned exp_rd_data[]
  );
    sgmii_seq_item req;
    byte unsigned  tx_frame[];
    byte unsigned  exp_frame[];

    build_eth_tunnel_frame(
      tx_frame, fpga_mac, host_mac, rx_seq_num++,
      req_op, tag, attr, 8'h00, byte_len, addr, wr_data
    );

    build_eth_tunnel_frame(
      exp_frame, host_mac, fpga_mac, 8'h00,
      exp_rsp_op, tag, 8'h00, exp_status,
      (exp_rd_data.size() > 0) ? 16'(exp_rd_data.size()) : 16'd0,
      (req_op == TUNNEL_OP_STATUS_REQ) ? addr : 64'd0,
      exp_rd_data
    );

    scb.expect_frame(exp_frame);

    req = sgmii_seq_item::type_id::create($sformatf("tunnel_cmd_%0h", tag));
    start_item(req);
    req.ipg_cycles     = 16;
    req.inject_crc_err = 1'b0;
    req.inject_tx_er   = 1'b0;
    req.payload        = tx_frame;
    req.fcs            = sgmii_seq_item::calc_eth_crc32(req.payload);
    finish_item(req);
  endtask
endclass

class kcu105_ddr4_smoke_seq extends kcu105_ddr4_tunnel_base_seq;
  `uvm_object_utils(kcu105_ddr4_smoke_seq)

  function new(string name = "kcu105_ddr4_smoke_seq");
    super.new(name);
  endfunction

  task body();
    byte unsigned empty_b[];
    byte unsigned wr_b[];

    empty_b = new[0];

    send_tunnel_cmd(
      TUNNEL_OP_STATUS_REQ, 8'h01, 8'h00, 16'd0, 64'h0000_0000_0000_1000, empty_b,
      TUNNEL_OP_STATUS_RESP, TUNNEL_STS_OK, empty_b
    );

    wr_b = new[64];
    for (int i = 0; i < 64; i++) wr_b[i] = 8'h30 + i[7:0];
    send_tunnel_cmd(
      TUNNEL_OP_WRITE_REQ, 8'h02, 8'h00, 16'd64, 64'h0000_0000_0000_1000, wr_b,
      TUNNEL_OP_WRITE_RESP, TUNNEL_STS_OK, empty_b
    );

    send_tunnel_cmd(
      TUNNEL_OP_READ_REQ, 8'h03, 8'h00, 16'd64, 64'h0000_0000_0000_1000, empty_b,
      TUNNEL_OP_READ_RESP, TUNNEL_STS_OK, wr_b
    );

    send_tunnel_cmd(
      TUNNEL_OP_READ_REQ, 8'h04, 8'h00, 16'd8, 64'h0000_0000_8000_0000, empty_b,
      TUNNEL_OP_READ_RESP, TUNNEL_STS_ACCESS_ERR, empty_b
    );
  endtask
endclass

class kcu105_ddr4_burst_seq extends kcu105_ddr4_tunnel_base_seq;
  `uvm_object_utils(kcu105_ddr4_burst_seq)

  function new(string name = "kcu105_ddr4_burst_seq");
    super.new(name);
  endfunction

  task body();
    byte unsigned empty_b[];
    byte unsigned blk_data[4][];

    empty_b = new[0];

    for (int b = 0; b < 4; b++) begin
      blk_data[b] = new[256];
      for (int i = 0; i < 256; i++) blk_data[b][i] = byte'($urandom());
      send_tunnel_cmd(
        TUNNEL_OP_WRITE_REQ, 8'h20 + b[7:0], 8'h00, 16'd256, 64'(b * 32'h2000), blk_data[b],
        TUNNEL_OP_WRITE_RESP, TUNNEL_STS_OK, empty_b
      );
    end

    for (int b = 0; b < 4; b++) begin
      send_tunnel_cmd(
        TUNNEL_OP_READ_REQ, 8'h30 + b[7:0], 8'h00, 16'd256, 64'(b * 32'h2000), empty_b,
        TUNNEL_OP_READ_RESP, TUNNEL_STS_OK, blk_data[b]
      );
    end
  endtask
endclass

class kcu105_mdio_slave_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(kcu105_mdio_slave_seq)

  function new(string name = "kcu105_mdio_slave_seq");
    super.new(name);
  endfunction

  task body();
    mdio_seq_item req;
    forever begin
      req = mdio_seq_item::type_id::create("mdio_slv_req");
      start_item(req);
      finish_item(req);
    end
  endtask
endclass

`endif
