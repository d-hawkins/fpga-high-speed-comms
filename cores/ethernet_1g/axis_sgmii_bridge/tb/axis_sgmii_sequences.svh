`ifndef AXIS_SGMII_SEQUENCES_SVH
`define AXIS_SGMII_SEQUENCES_SVH

// MDIO Clause 37 Auto-Negotiation bring-up sequence (for ENABLE_AN == 1)
class axis_sgmii_mdio_linkup_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(axis_sgmii_mdio_linkup_seq)

  bit [4:0]      phy_addr     = 5'd1;
  sgmii_accessor sgmii_rx_acc = null;
  bit [15:0]     bmsr_val     = 16'h0000;
  bit [15:0]     lpa_val      = 16'h0000;
  int            max_polls    = 40;

  function new(string name = "axis_sgmii_mdio_linkup_seq");
    super.new(name);
  endfunction

  local task mdio_write(bit [4:0] reg_addr, bit [15:0] data);
    mdio_seq_item req = mdio_seq_item::type_id::create("mdio_wr");
    start_item(req);
    req.preamble_len = 32;
    req.clause       = MDIO_CLAUSE_22;
    req.op           = MDIO_WRITE;
    req.phy_addr     = phy_addr;
    req.reg_dev_addr = reg_addr;
    req.data         = data;
    finish_item(req);
  endtask

  local task mdio_read(bit [4:0] reg_addr, output bit [15:0] data);
    mdio_seq_item req = mdio_seq_item::type_id::create("mdio_rd");
    start_item(req);
    req.preamble_len = 32;
    req.clause       = MDIO_CLAUSE_22;
    req.op           = MDIO_READ;
    req.phy_addr     = phy_addr;
    req.reg_dev_addr = reg_addr;
    finish_item(req);
    data = req.data;
  endtask

  virtual task body();
    bit an_done = 1'b0;
    bit link_up = 1'b0;

    // 1. Advertise SGMII MAC capability (AN_ADV Reg 4 = 0x0001)
    mdio_write(5'd4, 16'h0001);

    // 2. Enable & Restart Auto-Negotiation, Full-Duplex, 1000M (BMCR Reg 0 = 0x1340)
    mdio_write(5'd0, 16'h1340);

    // 3. Trigger link partner /C1/C2/ -> /I1/I2/ exchange
    if (sgmii_rx_acc != null) begin
      sgmii_rx_acc.restart_an();
    end

    // 4. Poll BMSR (Reg 1) until bit 5 (AN Complete) and bit 2 (Link Status) are both 1
    for (int poll = 0; poll < max_polls; poll++) begin
      mdio_read(5'd1, bmsr_val);
      if (bmsr_val != 16'hFFFF) begin
        an_done = bmsr_val[5];
        link_up = bmsr_val[2];
      end else begin
        an_done = 1'b0;
        link_up = 1'b0;
      end
      if (an_done && link_up) break;
    end

    if (!(an_done && link_up)) begin
      `uvm_fatal("MDIO_AN_TIMEOUT", $sformatf("PG047 failed AN & Link Up after %0d polls (BMSR=0x%04h)", max_polls, bmsr_val))
    end

    mdio_read(5'd5, lpa_val);
    `uvm_info("MDIO_AN", $sformatf("SGMII Link Up! BMSR=0x%04h, LPA=0x%04h", bmsr_val, lpa_val), UVM_LOW)
  endtask
endclass

// Builds and sends 1 Ethernet Tunnel frame over serial 1.25 Gbps SGMII RX
class axis_sgmii_frame_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(axis_sgmii_frame_seq)

  bit [47:0]    dst_mac        = 48'h02_00_00_00_00_01;
  bit [47:0]    src_mac        = 48'h02_00_00_00_00_02;
  bit [15:0]    ethertype      = 16'h88B5;
  bit           is_sop         = 1'b1;
  bit           is_eop         = 1'b1;
  bit           is_ctrl        = 1'b0;
  bit [1:0]     ctrl_op        = 2'b00;
  bit [7:0]     seq_num        = 8'd0;
  byte unsigned data_bytes[$];
  bit           inject_crc_err = 1'b0;
  bit           inject_tx_er   = 1'b0;
  int unsigned  ipg_cycles     = 16;

  function new(string name = "axis_sgmii_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req     = sgmii_seq_item::type_id::create("sgmii_rx_frm");
    int unsigned   plen    = is_ctrl ? 0 : data_bytes.size();
    int unsigned   pad_len = (plen < 42) ? (42 - plen) : 0;

    start_item(req);
    req.ipg_cycles     = ipg_cycles;
    req.inject_crc_err = inject_crc_err;
    req.inject_tx_er   = inject_tx_er;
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
    req.payload.push_back(plen[15:8]);
    req.payload.push_back(plen[7:0]);

    for (int unsigned i = 0; i < plen; i++) begin
      req.payload.push_back(data_bytes[i]);
    end
    for (int unsigned p = 0; p < pad_len; p++) begin
      req.payload.push_back(8'h00);
    end
    req.fcs = sgmii_seq_item::calc_eth_crc32(req.payload);
    finish_item(req);
  endtask
endclass

`endif
