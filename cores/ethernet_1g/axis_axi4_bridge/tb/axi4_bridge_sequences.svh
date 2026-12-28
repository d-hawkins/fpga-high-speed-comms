`ifndef AXI4_BRIDGE_SEQUENCES_SVH
`define AXI4_BRIDGE_SEQUENCES_SVH

class axi4_bridge_eth_base_seq extends uvm_sequence #(axis_seq_item);
  `uvm_object_utils(axi4_bridge_eth_base_seq)

  axi4_bridge_scoreboard scb;

  function new(string name = "axi4_bridge_eth_base_seq");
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

class axi4_bridge_slave_reactive_seq extends axi4_bridge_eth_base_seq;
  `uvm_object_utils(axi4_bridge_slave_reactive_seq)

  int unsigned max_ready_delay = 1;

  function new(string name = "axi4_bridge_slave_reactive_seq");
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

// Host -> FPGA Master sequence (burst write/read, unaligned write/read, ACCESS_ERR, BUS_ERR)
class axi4_bridge_master_seq extends axi4_bridge_eth_base_seq;
  `uvm_object_utils(axi4_bridge_master_seq)

  function new(string name = "axi4_bridge_master_seq");
    super.new(name);
  endfunction

  virtual task body();
    byte unsigned hdr[], wr_pkt[], exp_wr_rsp[], rd_pkt[], exp_rd_hdr[], exp_rd_rsp[];

    // 1. 32-byte (4 x 64-bit beats) INCR Write & Read to DDR4 window (0x8000_0100)
    build_hdr(hdr, TUNNEL_OP_WRITE_REQ, 8'h10, 8'h00, 8'h00, 16'd32, 64'h0000_0000_8000_0100);
    wr_pkt = new[48];
    for (int i = 0; i < 16; i++) wr_pkt[i] = hdr[i];
    for (int i = 0; i < 32; i++) wr_pkt[16 + i] = 8'h20 + i[7:0];
    build_hdr(exp_wr_rsp, TUNNEL_OP_WRITE_RESP, 8'h10, 8'h00, TUNNEL_STS_OK, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_wr_rsp);
    send_eth_frame(wr_pkt);

    build_hdr(rd_pkt, TUNNEL_OP_READ_REQ, 8'h11, 8'h00, 8'h00, 16'd32, 64'h0000_0000_8000_0100);
    build_hdr(exp_rd_hdr, TUNNEL_OP_READ_RESP, 8'h11, 8'h00, TUNNEL_STS_OK, 16'd32, 64'h0);
    exp_rd_rsp = new[48];
    for (int i = 0; i < 16; i++) exp_rd_rsp[i] = exp_rd_hdr[i];
    for (int i = 0; i < 32; i++) exp_rd_rsp[16 + i] = 8'h20 + i[7:0];
    scb.expect_eth_pkt(exp_rd_rsp);
    send_eth_frame(rd_pkt);

    // 2. Unaligned 5-byte Write & Read at 0x8000_0203
    build_hdr(hdr, TUNNEL_OP_WRITE_REQ, 8'h12, 8'h00, 8'h00, 16'd5, 64'h0000_0000_8000_0203);
    wr_pkt = new[21];
    for (int i = 0; i < 16; i++) wr_pkt[i] = hdr[i];
    for (int i = 0; i < 5; i++)  wr_pkt[16 + i] = 8'hA0 + i[7:0];
    build_hdr(exp_wr_rsp, TUNNEL_OP_WRITE_RESP, 8'h12, 8'h00, TUNNEL_STS_OK, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_wr_rsp);
    send_eth_frame(wr_pkt);

    build_hdr(rd_pkt, TUNNEL_OP_READ_REQ, 8'h13, 8'h00, 8'h00, 16'd5, 64'h0000_0000_8000_0203);
    build_hdr(exp_rd_hdr, TUNNEL_OP_READ_RESP, 8'h13, 8'h00, TUNNEL_STS_OK, 16'd5, 64'h0);
    exp_rd_rsp = new[21];
    for (int i = 0; i < 16; i++) exp_rd_rsp[i] = exp_rd_hdr[i];
    for (int i = 0; i < 5; i++)  exp_rd_rsp[16 + i] = 8'hA0 + i[7:0];
    scb.expect_eth_pkt(exp_rd_rsp);
    send_eth_frame(rd_pkt);

    // 3. Out-of-range address (0x9000_0000 outside 0x8000_0000..0x8FFF_FFFF) -> ACCESS_ERR (0x01)
    build_hdr(hdr, TUNNEL_OP_WRITE_REQ, 8'h14, 8'h00, 8'h00, 16'd8, 64'h0000_0000_9000_0000);
    wr_pkt = new[24];
    for (int i = 0; i < 16; i++) wr_pkt[i] = hdr[i];
    for (int i = 0; i < 8; i++)  wr_pkt[16 + i] = 8'hFF;
    build_hdr(exp_wr_rsp, TUNNEL_OP_WRITE_RESP, 8'h14, 8'h00, TUNNEL_STS_ACCESS_ERR, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_wr_rsp);
    send_eth_frame(wr_pkt);

    // 4. Downstream AXI SLVERR region (0x8000_F000) -> BUS_ERR (0x02)
    build_hdr(rd_pkt, TUNNEL_OP_READ_REQ, 8'h15, 8'h00, 8'h00, 16'd8, 64'h0000_0000_8000_F000);
    build_hdr(exp_rd_rsp, TUNNEL_OP_READ_RESP, 8'h15, 8'h00, TUNNEL_STS_BUS_ERR, 16'd0, 64'h0);
    scb.expect_eth_pkt(exp_rd_rsp);
    send_eth_frame(rd_pkt);
  endtask
endclass

// DFT Status/Loopback sequence
class axi4_bridge_dft_seq extends axi4_bridge_eth_base_seq;
  `uvm_object_utils(axi4_bridge_dft_seq)

  function new(string name = "axi4_bridge_dft_seq");
    super.new(name);
  endfunction

  virtual task body();
    byte unsigned req_pkt[], exp_pkt[];
    build_hdr(req_pkt, TUNNEL_OP_STATUS_REQ, 8'h51, 8'h00, 8'h00, 16'd0, 64'h0000_0000_8000_0000);
    build_hdr(exp_pkt, TUNNEL_OP_STATUS_RESP, 8'h51, 8'h00, TUNNEL_STS_OK, 16'd0, 64'h0000_0000_8000_0000);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);

    build_hdr(req_pkt, TUNNEL_OP_STATUS_REQ, 8'h52, 8'h10, 8'h00, 16'd0, 64'h0000_0000_9000_0000);
    build_hdr(exp_pkt, TUNNEL_OP_STATUS_RESP, 8'h52, 8'h10, TUNNEL_STS_ACCESS_ERR, 16'd0, 64'h0000_0000_9000_0000);
    scb.expect_eth_pkt(exp_pkt);
    send_eth_frame(req_pkt);
  endtask
endclass

// FPGA Master -> Host Slave sequence (including oversized burst split across multiple frames + DECERR)
class axi4_bridge_axi_mst_seq extends uvm_sequence #(axi4_seq_item);
  `uvm_object_utils(axi4_bridge_axi_mst_seq)

  function new(string name = "axi4_bridge_axi_mst_seq");
    super.new(name);
  endfunction

  virtual task body();
    axi4_seq_item wr_tr, rd_tr;

    // 1. 12-beat (96-byte) burst (> MAX_PAYLOAD_BYTES=64 in TB -> automatically splits into 64B + 32B packets!)
    wr_tr = axi4_seq_item::type_id::create("slv_wr_tr");
    start_item(wr_tr);
    wr_tr.op    = AXI4_WRITE;
    wr_tr.id    = 4'h3;
    wr_tr.addr  = 64'h0000_0001_0000_0000;
    wr_tr.len   = 8'd11; // 12 beats = 96 bytes
    wr_tr.size  = 3'd3;
    wr_tr.burst = AXI4_BURST_INCR;
    wr_tr.addr_delay = 0; wr_tr.beat_delay = 0; wr_tr.resp_delay = 0;
    wr_tr.allocate_beats(12);
    for (int i = 0; i < 12; i++) begin
      wr_tr.data[i][63:0] = 64'h5500_0000_0000_0000 + i;
      wr_tr.wstrb[i][7:0] = 8'hFF;
    end
    finish_item(wr_tr);
    if (wr_tr.bresp != AXI4_RESP_OKAY) begin
      `uvm_error("SLV_WR_ERR", $sformatf("Expected OKAY on split write, got %s", wr_tr.bresp.name()))
    end

    // 2. Read back the 12 beats (96 bytes -> splits into 64B + 32B read packets)
    rd_tr = axi4_seq_item::type_id::create("slv_rd_tr");
    start_item(rd_tr);
    rd_tr.op    = AXI4_READ;
    rd_tr.id    = 4'h3;
    rd_tr.addr  = 64'h0000_0001_0000_0000;
    rd_tr.len   = 8'd11;
    rd_tr.size  = 3'd3;
    rd_tr.burst = AXI4_BURST_INCR;
    rd_tr.addr_delay = 0; rd_tr.beat_delay = 0; rd_tr.resp_delay = 0;
    rd_tr.allocate_beats(12);
    finish_item(rd_tr);
    for (int i = 0; i < 12; i++) begin
      logic [63:0] exp_w = 64'h5500_0000_0000_0000 + i;
      if (rd_tr.data[i][63:0] !== exp_w || rd_tr.rresp[i] != AXI4_RESP_OKAY) begin
        `uvm_error("SLV_RD_MISMATCH", $sformatf("Beat[%0d] exp=0x%016h got=0x%016h resp=%s",
                   i, exp_w, rd_tr.data[i][63:0], rd_tr.rresp[i].name()))
      end
    end

    // 3. Out-of-range Host window access (0x0000_0002_0000_0000 outside 0x0000_0001_xxxx_xxxx) -> DECERR
    rd_tr = axi4_seq_item::type_id::create("slv_decerr_tr");
    start_item(rd_tr);
    rd_tr.op    = AXI4_READ;
    rd_tr.id    = 4'h4;
    rd_tr.addr  = 64'h0000_0002_0000_0000;
    rd_tr.len   = 8'd1;
    rd_tr.size  = 3'd3;
    rd_tr.burst = AXI4_BURST_INCR;
    rd_tr.addr_delay = 0; rd_tr.beat_delay = 0; rd_tr.resp_delay = 0;
    rd_tr.allocate_beats(2);
    finish_item(rd_tr);
    if (rd_tr.rresp[0] != AXI4_RESP_DECERR) begin
      `uvm_error("SLV_DECERR", $sformatf("Expected DECERR on out-of-window read, got %s", rd_tr.rresp[0].name()))
    end
  endtask
endclass

`endif
