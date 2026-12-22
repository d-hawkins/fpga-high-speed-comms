`ifndef AXIS_GMII_SEQUENCES_SVH
`define AXIS_GMII_SEQUENCES_SVH

class bridge_axil_rw_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(bridge_axil_rw_seq)

  axil_op_e    op   = AXIL_READ;
  logic [31:0] addr = 32'h0;
  logic [31:0] data = 32'h0;

  function new(string name = "bridge_axil_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    axil_seq_item req = axil_seq_item::type_id::create("axil_req");
    start_item(req);
    assert(req.randomize() with {
      op         == local::op;
      addr       == local::addr;
      data       == local::data;
      wstrb      == 4'hF;
      addr_delay == 0;
      data_delay == 0;
      resp_delay == 0;
    });
    finish_item(req);
    if (op == AXIL_READ) data = req.data[31:0];
  endtask
endclass

class bridge_axis_pkt_seq extends uvm_sequence #(axis_seq_item);
  `uvm_object_utils(bridge_axis_pkt_seq)

  int unsigned pkt_len      = 64;
  int unsigned max_idle_cyc = 0;

  function new(string name = "bridge_axis_pkt_seq");
    super.new(name);
  endfunction

  virtual task body();
    axis_seq_item req;
    for (int unsigned i = 0; i < pkt_len; i++) begin
      req = axis_seq_item::type_id::create($sformatf("beat_%0d", i));
      start_item(req);
      assert(req.randomize() with {
        tlast       == (i == pkt_len - 1);
        tuser       == '0;
        idle_cycles <= max_idle_cyc;
      });
      finish_item(req);
    end
  endtask
endclass

class bridge_gmii_frame_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(bridge_gmii_frame_seq)

  bit [47:0]    dst_mac        = 48'h02_00_00_00_00_01;
  bit [47:0]    src_mac        = 48'h02_00_00_00_00_02;
  bit [15:0]    ethertype      = 16'h88B5;
  bit           is_sop         = 1'b1;
  bit           is_eop         = 1'b1;
  bit           is_ctrl        = 1'b0;
  bit [1:0]     ctrl_op        = 2'b00;
  bit [7:0]     seq_num        = 8'd0;
  byte unsigned data_bytes[$];
  bit           override_plen  = 1'b0;
  bit [15:0]    custom_plen    = 16'd0;
  bit           inject_crc_err = 1'b0;
  bit           inject_rx_er   = 1'b0;
  int unsigned  ipg_cycles     = 16;

  function new(string name = "bridge_gmii_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req = gmii_seq_item::type_id::create("gmii_rx_frm");
    int unsigned plen     = is_ctrl ? 0 : data_bytes.size();
    bit [15:0]   hdr_plen = override_plen ? custom_plen : plen[15:0];
    int unsigned pad_len  = (plen < 42) ? (42 - plen) : 0;

    start_item(req);
    req.ipg_cycles     = ipg_cycles;
    req.inject_crc_err = inject_crc_err;
    req.inject_tx_er   = inject_rx_er;
    req.payload.delete();

    req.payload.push_back(dst_mac[47:40]);
    req.payload.push_back(dst_mac[39:32]);
    req.payload.push_back(dst_mac[31:24]);
    req.payload.push_back(dst_mac[23:16]);
    req.payload.push_back(dst_mac[15:8]);
    req.payload.push_back(dst_mac[7:0]);
    req.payload.push_back(src_mac[47:40]);
    req.payload.push_back(src_mac[39:32]);
    req.payload.push_back(src_mac[31:24]);
    req.payload.push_back(src_mac[23:16]);
    req.payload.push_back(src_mac[15:8]);
    req.payload.push_back(src_mac[7:0]);
    req.payload.push_back(ethertype[15:8]);
    req.payload.push_back(ethertype[7:0]);
    req.payload.push_back(is_ctrl ? {3'b000, ctrl_op, 1'b1, 2'b00}
                                  : {6'b000000, is_sop, is_eop});
    req.payload.push_back(seq_num);
    req.payload.push_back(hdr_plen[15:8]);
    req.payload.push_back(hdr_plen[7:0]);

    for (int unsigned i = 0; i < plen; i++) begin
      req.payload.push_back(data_bytes[i]);
    end
    for (int unsigned p = 0; p < pad_len; p++) begin
      req.payload.push_back(8'h00);
    end
    req.fcs = gmii_seq_item::calc_eth_crc32(req.payload);
    finish_item(req);
  endtask
endclass

class bridge_axis_slave_resp_seq extends uvm_sequence #(axis_seq_item);
  `uvm_object_utils(bridge_axis_slave_resp_seq)

  int unsigned max_idle_cyc = 0;

  function new(string name = "bridge_axis_slave_resp_seq");
    super.new(name);
  endfunction

  virtual task body();
    axis_seq_item req;
    forever begin
      req = axis_seq_item::type_id::create("slv_beat");
      start_item(req);
      assert(req.randomize() with {
        idle_cycles <= max_idle_cyc;
      });
      finish_item(req);
    end
  endtask
endclass

`endif

