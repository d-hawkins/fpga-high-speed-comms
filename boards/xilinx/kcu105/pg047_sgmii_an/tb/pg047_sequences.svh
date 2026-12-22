`ifndef PG047_SEQUENCES_SVH
`define PG047_SEQUENCES_SVH

// MDIO sequence to configure PG047 Auto-Negotiation and poll until Link Up
class pg047_mdio_linkup_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(pg047_mdio_linkup_seq)

  bit [4:0]      phy_addr     = 5'd1;
  sgmii_accessor sgmii_rx_acc = null;
  bit [15:0]     bmsr_val     = 16'h0000;
  bit [15:0]     lpa_val      = 16'h0000;
  int            max_polls    = 40;

  function new(string name = "pg047_mdio_linkup_seq");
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

    // 1. Program Register 4 (AN_ADV = 0x0001) so PG047 advertises SGMII MAC capability
    `uvm_info("MDIO_AN", $sformatf("Programming PG047 AN_ADV (PHY=%0d, Reg 4 = 0x0001) for SGMII mode...", phy_addr), UVM_LOW)
    mdio_write(5'd4, 16'h0001);

    // 2. Enable Auto-Negotiation (bit 12) and Restart AN (bit 9), Full-Duplex (bit 8), 1000M (bit 6)
    `uvm_info("MDIO_AN", $sformatf("Configuring PG047 BMCR (PHY=%0d, Reg 0 = 0x1340) to start SGMII AN...", phy_addr), UVM_LOW)
    mdio_write(5'd0, 16'h1340);

    // 3. Now that PG047 has latched AN_ADV and BMCR and restarted AN, trigger the link partner's
    //    /C1/C2/ Auto-Negotiation exchange so PG047 sees /C1/C2/ followed by /I1/I2/ idles.
    if (sgmii_rx_acc != null) begin
      sgmii_rx_acc.restart_an();
    end

    // 4. Poll BMSR (Reg 1) until bit 5 (AN Complete) and bit 2 (Link Status) are both 1
    for (int poll = 0; poll < max_polls; poll++) begin
      mdio_read(5'd1, bmsr_val);
      if (bmsr_val != 16'hffff) begin
        an_done = bmsr_val[5];
        link_up = bmsr_val[2];
      end else begin
        an_done = 1'b0;
        link_up = 1'b0;
      end
      `uvm_info("MDIO_AN", $sformatf("Poll #%0d: BMSR (Reg 1) = 0x%04h [AN_Done=%0b, Link=%0b]",
                poll + 1, bmsr_val, an_done, link_up), UVM_MEDIUM)
      if (an_done && link_up) break;
    end

    if (!(an_done && link_up)) begin
      `uvm_fatal("MDIO_AN_TIMEOUT", $sformatf("PG047 failed to achieve AN & Link Up after %0d polls (BMSR=0x%04h)", max_polls, bmsr_val))
    end

    // 5. Read Link Partner Ability (Reg 5) to confirm resolved SGMII speed/duplex
    mdio_read(5'd5, lpa_val);
    `uvm_info("MDIO_AN", $sformatf("SGMII Link Up! BMSR=0x%04h, LPA(Reg 5)=0x%04h", bmsr_val, lpa_val), UVM_LOW)
  endtask
endclass

// Randomized SGMII -> GMII traffic sequence
class pg047_sgmii_traffic_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(pg047_sgmii_traffic_seq)

  int unsigned num_frames = 6;

  function new(string name = "pg047_sgmii_traffic_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req;
    for (int unsigned i = 0; i < num_frames; i++) begin
      req = sgmii_seq_item::type_id::create($sformatf("s2g_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() >= 46;
        payload.size() <= 160;
        ipg_cycles     inside {[12:20]};
        inject_crc_err == 1'b0;
        inject_tx_er   == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize SGMII frame")
      end
      finish_item(req);
    end
  endtask
endclass

// Randomized GMII -> SGMII traffic sequence
class pg047_gmii_traffic_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(pg047_gmii_traffic_seq)

  int unsigned num_frames = 6;

  function new(string name = "pg047_gmii_traffic_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req;
    for (int unsigned i = 0; i < num_frames; i++) begin
      req = gmii_seq_item::type_id::create($sformatf("g2s_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() >= 46;
        payload.size() <= 160;
        ipg_cycles     inside {[12:20]};
        inject_crc_err == 1'b0;
        inject_tx_er   == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize GMII frame")
      end
      finish_item(req);
    end
  endtask
endclass

// Error injection & recovery SGMII -> GMII sequence (clean, bad-FCS, /V/ error symbol, clean)
class pg047_sgmii_err_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(pg047_sgmii_err_seq)

  function new(string name = "pg047_sgmii_err_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req;
    // Pattern: [0]=Clean, [1]=Bad FCS, [2]=Clean, [3]=/V/ (K30.7) Error, [4]=Bad FCS, [5]=Clean
    bit crc_pattern[6] = '{1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0};
    bit er_pattern[6]  = '{1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0};

    for (int i = 0; i < 6; i++) begin
      req = sgmii_seq_item::type_id::create($sformatf("s2g_err_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() >= 64;
        payload.size() <= 140;
        ipg_cycles     inside {[16:24]};
        inject_crc_err == crc_pattern[i];
        inject_tx_er   == er_pattern[i];
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize SGMII error frame")
      end
      finish_item(req);
    end
  endtask
endclass

// Error injection & recovery GMII -> SGMII sequence (clean, bad-FCS, gmii_tx_er, clean)
class pg047_gmii_err_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(pg047_gmii_err_seq)

  function new(string name = "pg047_gmii_err_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req;
    bit crc_pattern[6] = '{1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0};
    bit er_pattern[6]  = '{1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0};

    for (int i = 0; i < 6; i++) begin
      req = gmii_seq_item::type_id::create($sformatf("g2s_err_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() >= 64;
        payload.size() <= 140;
        ipg_cycles     inside {[16:24]};
        inject_crc_err == crc_pattern[i];
        inject_tx_er   == er_pattern[i];
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize GMII error frame")
      end
      finish_item(req);
    end
  endtask
endclass

// Frame size boundary (46B min -> 1500B max) & minimum 12-cycle IPG stress SGMII -> GMII sequence
class pg047_sgmii_stress_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(pg047_sgmii_stress_seq)

  function new(string name = "pg047_sgmii_stress_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req;
    int unsigned sizes[6] = '{46, 47, 512, 1024, 1499, 1500};

    foreach (sizes[i]) begin
      req = sgmii_seq_item::type_id::create($sformatf("s2g_stress_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() == sizes[i];
        ipg_cycles     == 12;
        inject_crc_err == 1'b0;
        inject_tx_er   == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize SGMII stress frame")
      end
      finish_item(req);
    end
  endtask
endclass

// Frame size boundary (46B min -> 1500B max) & minimum 12-cycle IPG stress GMII -> SGMII sequence
class pg047_gmii_stress_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(pg047_gmii_stress_seq)

  function new(string name = "pg047_gmii_stress_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req;
    int unsigned sizes[6] = '{46, 47, 512, 1024, 1499, 1500};

    foreach (sizes[i]) begin
      req = gmii_seq_item::type_id::create($sformatf("g2s_stress_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() == sizes[i];
        ipg_cycles     == 12;
        inject_crc_err == 1'b0;
        inject_tx_er   == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize GMII stress frame")
      end
      finish_item(req);
    end
  endtask
endclass

`endif
