`ifndef KCU105_SEQUENCES_SVH
`define KCU105_SEQUENCES_SVH

class kcu105_axil_base_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(kcu105_axil_base_seq)

  // axil_mdio_master register offsets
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

  // Clause 22 MDIO Write (OP = 2'b01)
  // ADDR_OP layout: [17:16] = op, [12:8] = phy_addr, [4:0] = reg_addr
  task mdio_c22_write(bit [4:0] phy, bit [4:0] reg_adr, bit [15:0] wdata);
    bit [31:0] st;
    axil_write(MDIO_WR_DATA, {16'd0, wdata});
    axil_write(MDIO_ADDR_OP, {14'd0, 2'b01, 3'd0, phy, 3'd0, reg_adr});
    do begin
      axil_read(MDIO_RD_STATUS, st);
    end while (st[31]); // bit 31 = stat_busy
    if (st[29]) begin
      `uvm_error("MDIO_SEQ", $sformatf("MDIO C22 write NO_ACK (phy=%0d reg=%0d)", phy, reg_adr))
    end
  endtask

  // Clause 22 MDIO Read (OP = 2'b10)
  // ADDR_OP layout: [17:16] = op, [12:8] = phy_addr, [4:0] = reg_addr
  task mdio_c22_read(bit [4:0] phy, bit [4:0] reg_adr, output bit [15:0] rdata);
    bit [31:0] st;
    axil_write(MDIO_ADDR_OP, {14'd0, 2'b10, 3'd0, phy, 3'd0, reg_adr});
    do begin
      axil_read(MDIO_RD_STATUS, st);
    end while (st[31]); // bit 31 = stat_busy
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

    // 1. Write GPIO Channel 1 (control = 0x0000_01A5 -> drives LEDs = 0xA5)
    axil_write(GPIO_BASE_ADDR + 32'h00, 32'h0000_01A5);

    // 2. Enable MDIO Master (reg_en = bit 31, clk_div = 4) and release eth_phy_rst_n (0x10 bit 31)
    axil_write(MDIO_CTRL_CONFIG,   32'h8000_0004);
    axil_write(MDIO_PHY_CTRL_STAT, 32'h8000_0000);

    // Poll GPIO2_DATA (status[16] = eth_reset_n) until PG047 MMCM and IDELAYCTRL lock
    polls = 0;
    do begin
      axil_read(GPIO_BASE_ADDR + 32'h08, rdata32);
      polls++;
      if (polls > 500) begin
        `uvm_fatal("BRINGUP", "Timed out waiting for status[16] == eth_reset_n")
      end
    end while (rdata32[16] !== 1'b1);
    `uvm_info("BRINGUP", $sformatf("PG047 eth_reset_n (status[16]) asserted after %0d polls (status=0x%08h)", polls, rdata32), UVM_LOW)

    // 3. Verify MDIO access to external Marvell 88E1111 PHY (phyaddr = 7)
    mdio_c22_write(MARVELL_PHY_ADDR, 5'd0, 16'h1140);
    mdio_c22_read (MARVELL_PHY_ADDR, 5'd0, rdata16);
    if (rdata16 !== 16'h1140) begin
      `uvm_error("BRINGUP", $sformatf("External Marvell PHY Control Reg mismatch: expected 0x1140, got 0x%04h", rdata16))
    end else begin
      `uvm_info("BRINGUP", $sformatf("External Marvell PHY Control Reg = 0x%04h", rdata16), UVM_LOW)
    end

    // 4. When ENABLE_AN == 1, advertise SGMII MAC capability and restart AN on PG047 (phyaddr = 1)
    if (enable_an) begin
      mdio_c22_write(PG047_PHY_ADDR, 5'd4, 16'h0001); // AN_ADV Reg 4 = 0x0001
      mdio_c22_write(PG047_PHY_ADDR, 5'd0, 16'h1340); // BMCR Reg 0 = 0x1340 (Enable + Restart AN, 1000M FD)
      mdio_c22_read (PG047_PHY_ADDR, 5'd0, rdata16);
      `uvm_info("BRINGUP", $sformatf("PG047 PCS/PMA Control Reg = 0x%04h", rdata16), UVM_LOW)
    end

    // 5. Verify axis_gmii_bridge default control register (0x07) & LINK_INFO (0x3C)
    axil_read(BRIDGE_BASE_ADDR + 32'h00, rdata32);
    `uvm_info("BRINGUP", $sformatf("AXIS-SGMII Bridge Reg 0x00 = 0x%08h", rdata32), UVM_LOW)

    axil_read(BRIDGE_BASE_ADDR + 32'h3C, rdata32);
    `uvm_info("BRINGUP", $sformatf("AXIS-SGMII Bridge Reg 0x3C (LINK_INFO) = 0x%08h (ENABLE_AN=%0b, status_vector=0x%04h)",
              rdata32, rdata32[31], rdata32[15:0]), UVM_LOW)
    if (rdata32[31] !== enable_an) begin
      `uvm_error("BRINGUP", $sformatf("Bridge LINK_INFO[31] ENABLE_AN mismatch: expected %0b, got %0b", enable_an, rdata32[31]))
    end
  endtask
endclass

// Builds and sends valid 18B-header Ethernet Tunnel frames into KCU105 SGMII RX
class kcu105_sgmii_traffic_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(kcu105_sgmii_traffic_seq)

  int unsigned num_frames = 4;
  bit [47:0]   dst_mac    = 48'h02_00_00_00_00_01; // Matches bridge default cfg_local_mac
  bit [47:0]   src_mac    = 48'h02_00_00_00_00_02;
  bit [15:0]   ethertype  = 16'h88B5;

  function new(string name = "kcu105_sgmii_traffic_seq");
    super.new(name);
  endfunction

  task body();
    sgmii_seq_item req;
    int unsigned   plen;
    int unsigned   pad_len;

    for (int unsigned i = 0; i < num_frames; i++) begin
      plen    = 48 + (i * 16);
      pad_len = (plen < 42) ? (42 - plen) : 0;

      req = sgmii_seq_item::type_id::create($sformatf("frame_%0d", i));
      start_item(req);
      req.ipg_cycles     = 16;
      req.inject_crc_err = 1'b0;
      req.inject_tx_er   = 1'b0;
      req.payload.delete();

      // 18-byte Ethernet Tunnel Header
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
      req.payload.push_back(8'h03);       // flags: SOP=1, EOP=1
      req.payload.push_back(i[7:0]);      // seq_num
      req.payload.push_back(plen[15:8]);  // payload length [15:8]
      req.payload.push_back(plen[7:0]);   // payload length [7:0]

      for (int unsigned b = 0; b < plen; b++) begin
        req.payload.push_back(byte'($urandom()));
      end
      for (int unsigned p = 0; p < pad_len; p++) begin
        req.payload.push_back(8'h00);
      end
      req.fcs = sgmii_seq_item::calc_eth_crc32(req.payload);
      finish_item(req);
    end
  endtask
endclass

// Reactive slave responder sequence for the external Marvell 88E1111 PHY (phyaddr = 7)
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
