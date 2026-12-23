// ----------------------------------------------------------------------------
// axil_mdio_sequences.svh
//
// Reusable UVM sequences for MDIO slave response and AXI4-Lite MDIO Master
// verification scenarios.
// ----------------------------------------------------------------------------

`ifndef AXIL_MDIO_SEQUENCES_SVH
`define AXIL_MDIO_SEQUENCES_SVH

// ----------------------------------------------------------------------------
// Continuous MDIO Slave Responder Sequence
// Feeds dummy items to mdio_driver (MDIO_MODE_SLAVE) so exec_slave_rx_tx()
// continuously listens on the MDIO bus and serves/stores register data.
// ----------------------------------------------------------------------------
class mdio_slave_responder_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_slave_responder_seq)

  function new(string name = "mdio_slave_responder_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item item;
    forever begin
      item = mdio_seq_item::type_id::create("slv_rsp_item");
      start_item(item);
      finish_item(item);
    end
  endtask
endclass

// ----------------------------------------------------------------------------
// Base AXI4-Lite Sequence with Register & Polling Helpers
// ----------------------------------------------------------------------------
class axil_mdio_base_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(axil_mdio_base_seq)

  function new(string name = "axil_mdio_base_seq");
    super.new(name);
  endfunction

  task axil_write(
    input logic [4:0]  addr,
    input logic [31:0] data,
    input logic [3:0]  wstrb = 4'hF
  );
    axil_seq_item req = axil_seq_item::type_id::create("wr_req");
    start_item(req);
    if (!req.randomize() with {
      op    == AXIL_WRITE;
      addr  == local::addr;
      data  == local::data;
      wstrb == local::wstrb;
    }) begin
      `uvm_fatal("RAND_ERR", "Failed to randomize axil write item")
    end
    finish_item(req);
  endtask

  task axil_read(
    input  logic [4:0]  addr,
    output logic [31:0] data
  );
    axil_seq_item req = axil_seq_item::type_id::create("rd_req");
    start_item(req);
    if (!req.randomize() with {
      op   == AXIL_READ;
      addr == local::addr;
    }) begin
      `uvm_fatal("RAND_ERR", "Failed to randomize axil read item")
    end
    finish_item(req);
    data = req.data[31:0];
  endtask

  task configure_ctrl(
    input bit          en,
    input bit          c45_mode,
    input bit          pre_sup,
    input logic [15:0] clk_div
  );
    logic [31:0] val = {en, c45_mode, pre_sup, 13'd0, clk_div};
    axil_write(REG_CTRL_CONFIG, val);
  endtask

  task poll_mdio_done(
    output logic [15:0] rd_data,
    output bit          no_ack,
    input  int unsigned max_polls = 2000
  );
    logic [31:0] status;
    int unsigned cnt = 0;
    do begin
      axil_read(REG_RD_STATUS, status);
      cnt++;
    end while ((status[BIT_STAT_BUSY] || !status[BIT_STAT_DONE]) && cnt < max_polls);

    if (cnt >= max_polls) begin
      `uvm_error("POLL_TIMEOUT", $sformatf("MDIO transaction did not complete within %0d polls (status=0x%08h)", max_polls, status))
    end
    no_ack  = status[BIT_STAT_NO_ACK];
    rd_data = status[15:0];
  endtask

  // Execute a single Clause 22 Write
  task c22_write(
    input logic [4:0]  phy_addr,
    input logic [4:0]  reg_addr,
    input logic [15:0] wr_data
  );
    logic [15:0] dummy_rd;
    bit          no_ack;
    axil_write(REG_WR_DATA, {16'd0, wr_data});
    axil_write(REG_ADDR_OP, {14'd0, MDIO_WRITE, 3'd0, phy_addr, 3'd0, reg_addr});
    poll_mdio_done(dummy_rd, no_ack);
  endtask

  // Execute a single Clause 22 Read
  task c22_read(
    input  logic [4:0]  phy_addr,
    input  logic [4:0]  reg_addr,
    output logic [15:0] rd_data,
    output bit          no_ack
  );
    axil_write(REG_ADDR_OP, {14'd0, MDIO_READ, 3'd0, phy_addr, 3'd0, reg_addr});
    poll_mdio_done(rd_data, no_ack);
  endtask

  // Execute Clause 45 Address Frame
  task c45_set_addr(
    input logic [4:0]  prtad,
    input logic [4:0]  devad,
    input logic [15:0] reg_addr
  );
    logic [15:0] dummy_rd;
    bit          no_ack;
    axil_write(REG_WR_DATA, {16'd0, reg_addr});
    axil_write(REG_ADDR_OP, {14'd0, MDIO_C45_ADDR, 3'd0, prtad, 3'd0, devad});
    poll_mdio_done(dummy_rd, no_ack);
  endtask

  // Execute Clause 45 Write Frame
  task c45_write(
    input logic [4:0]  prtad,
    input logic [4:0]  devad,
    input logic [15:0] wr_data
  );
    logic [15:0] dummy_rd;
    bit          no_ack;
    axil_write(REG_WR_DATA, {16'd0, wr_data});
    axil_write(REG_ADDR_OP, {14'd0, MDIO_WRITE, 3'd0, prtad, 3'd0, devad});
    poll_mdio_done(dummy_rd, no_ack);
  endtask

  // Execute Clause 45 Read or Post-Read-Increment Frame
  task c45_read(
    input  logic [4:0]  prtad,
    input  logic [4:0]  devad,
    input  bit          post_inc,
    output logic [15:0] rd_data,
    output bit          no_ack
  );
    mdio_op_e op = post_inc ? MDIO_C45_READ_INC : MDIO_READ;
    axil_write(REG_ADDR_OP, {14'd0, op, 3'd0, prtad, 3'd0, devad});
    poll_mdio_done(rd_data, no_ack);
  endtask
endclass

// ----------------------------------------------------------------------------
// Sequence 1: Register Reset Defaults & Byte-Strobe Write Checks
// ----------------------------------------------------------------------------
class axil_mdio_reg_smoke_seq extends axil_mdio_base_seq;
  `uvm_object_utils(axil_mdio_reg_smoke_seq)

  function new(string name = "axil_mdio_reg_smoke_seq");
    super.new(name);
  endfunction

  virtual task body();
    logic [31:0] rdata;

    `uvm_info("SEQ", "Checking post-reset default register values...", UVM_LOW)
    axil_read(REG_CTRL_CONFIG,   rdata); // Default clk_div = 19 (0x13)
    axil_read(REG_ADDR_OP,       rdata);
    axil_read(REG_WR_DATA,       rdata);
    axil_read(REG_RD_STATUS,     rdata);
    axil_read(REG_PHY_CTRL_STAT, rdata);

    // Verify partial wstrb writes on CTRL_CONFIG and WR_DATA (with reg_en=0)
    `uvm_info("SEQ", "Testing byte-lane write strobes (wstrb)...", UVM_LOW)
    axil_write(REG_CTRL_CONFIG, 32'h0000_0005, 4'b0001); // clk_div[7:0] = 5
    axil_read(REG_CTRL_CONFIG, rdata);

    axil_write(REG_CTRL_CONFIG, 32'h0000_0200, 4'b0010); // clk_div[15:8] = 2 -> 0x0205
    axil_read(REG_CTRL_CONFIG, rdata);

    axil_write(REG_WR_DATA, 32'h0000_00A5, 4'b0001);
    axil_write(REG_WR_DATA, 32'h0000_5A00, 4'b0010);
    axil_read(REG_WR_DATA, rdata); // Expect 0x0000_5AA5
  endtask
endclass

// ----------------------------------------------------------------------------
// Sequence 2: Clause 22 Write & Readback Verification (Standard + Preamble Sup)
// ----------------------------------------------------------------------------
class axil_mdio_c22_rw_seq extends axil_mdio_base_seq;
  `uvm_object_utils(axil_mdio_c22_rw_seq)

  rand int unsigned num_txns = 12;
  rand logic [15:0] clk_div  = 16'd2; // Fast MDC for simulation

  function new(string name = "axil_mdio_c22_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    logic [15:0] exp_mem [bit [9:0]];
    logic [4:0]  phy;
    logic [4:0]  reg_a;
    logic [15:0] wval, rval;
    bit          no_ack;

    configure_ctrl(.en(1'b1), .c45_mode(1'b0), .pre_sup(1'b0), .clk_div(clk_div));

    // Read uninitialized PHY register first (slave returns 16'hDEAD)
    c22_read(5'h01, 5'h02, rval, no_ack);
    if (rval !== 16'hDEAD || no_ack !== 1'b0) begin
      `uvm_error("C22_SEQ", $sformatf("Expected 0xDEAD from uninitialized slave reg, got 0x%04h (no_ack=%0b)", rval, no_ack))
    end

    for (int i = 0; i < num_txns; i++) begin
      phy   = $urandom_range(0, 31);
      reg_a = $urandom_range(0, 31);
      wval  = $urandom();

      if (i == num_txns / 2) begin
        `uvm_info("C22_SEQ", "Enabling preamble suppression (pre_sup=1)...", UVM_LOW)
        configure_ctrl(.en(1'b1), .c45_mode(1'b0), .pre_sup(1'b1), .clk_div(clk_div));
      end

      c22_write(phy, reg_a, wval);
      exp_mem[{phy, reg_a}] = wval;

      c22_read(phy, reg_a, rval, no_ack);
      if (rval !== exp_mem[{phy, reg_a}] || no_ack !== 1'b0) begin
        `uvm_error("C22_SEQ", $sformatf("C22 Readback mismatch PHY=0x%02h REG=0x%02h: got 0x%04h, exp 0x%04h",
                   phy, reg_a, rval, exp_mem[{phy, reg_a}]))
      end
    end
  endtask
endclass

// ----------------------------------------------------------------------------
// Sequence 3: Clause 45 Address, Write, Read & Post-Read-Increment
// ----------------------------------------------------------------------------
class axil_mdio_c45_rw_seq extends axil_mdio_base_seq;
  `uvm_object_utils(axil_mdio_c45_rw_seq)

  logic [15:0] clk_div = 16'd2;

  function new(string name = "axil_mdio_c45_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    logic [4:0]  prtad = 5'h03;
    logic [4:0]  devad = 5'h01; // PMA/PMD
    logic [15:0] base_addr = 16'h1000;
    logic [15:0] rval;
    bit          no_ack;

    configure_ctrl(.en(1'b1), .c45_mode(1'b1), .pre_sup(1'b0), .clk_div(clk_div));

    // Write 4 consecutive MMD addresses
    for (int i = 0; i < 4; i++) begin
      c45_set_addr(prtad, devad, base_addr + i[15:0]);
      c45_write(prtad, devad, 16'hA000 + i[15:0]);
    end

    // Point back to base_addr and read first entry via standard C45 READ
    c45_set_addr(prtad, devad, base_addr);
    c45_read(prtad, devad, .post_inc(1'b0), .rd_data(rval), .no_ack(no_ack));
    if (rval !== 16'hA000 || no_ack) begin
      `uvm_error("C45_SEQ", $sformatf("C45 direct read mismatch: got 0x%04h, exp 0xA000", rval))
    end

    // Read entries 0..3 sequentially using C45 Post-Read-Increment
    for (int i = 0; i < 4; i++) begin
      c45_read(prtad, devad, .post_inc(1'b1), .rd_data(rval), .no_ack(no_ack));
      if (rval !== (16'hA000 + i[15:0]) || no_ack) begin
        `uvm_error("C45_SEQ", $sformatf("C45 post-inc[%0d] mismatch: got 0x%04h, exp 0x%04h",
                   i, rval, 16'hA000 + i[15:0]))
      end
    end
  endtask
endclass

// ----------------------------------------------------------------------------
// Sequence 4: PHY Reset, Sticky Interrupt, W1C, and MDIO Done IRQ Verification
// ----------------------------------------------------------------------------
class axil_mdio_phy_ctrl_irq_seq extends axil_mdio_base_seq;
  `uvm_object_utils(axil_mdio_phy_ctrl_irq_seq)

  axil_mdio_sb_accessor sb_acc;

  function new(string name = "axil_mdio_phy_ctrl_irq_seq");
    super.new(name);
  endfunction

  virtual task body();
    logic [31:0] rdata;
    logic [15:0] rd_val;
    bit          no_ack;

    if (sb_acc == null) begin
      `uvm_fatal("SEQ_CFG", "sb_acc handle not set on axil_mdio_phy_ctrl_irq_seq")
    end

    // 1. Verify phy_rst_n starts low after reset and toggles when bit 31 is written
    if (sb_acc.get_phy_rst_n() !== 1'b0) begin
      `uvm_error("PHY_RST", "Expected phy_rst_n == 0 after reset")
    end
    axil_write(REG_PHY_CTRL_STAT, 32'h8000_0000); // Deassert phy_rst_n = 1
    sb_acc.wait_cycles(2);
    if (sb_acc.get_phy_rst_n() !== 1'b1) begin
      `uvm_error("PHY_RST", "Expected phy_rst_n == 1 after setting bit 31")
    end

    // 2. Pulse external phy_int_n low -> verify sticky bit latches even after pulse ends
    sb_acc.set_phy_int_n(1'b0);
    sb_acc.wait_cycles(5);
    sb_acc.set_phy_int_n(1'b1);
    sb_acc.wait_cycles(5);

    axil_read(REG_PHY_CTRL_STAT, rdata);
    if (rdata[BIT_PHY_INT_ACT] !== 1'b0 || rdata[BIT_PHY_INT_STKY] !== 1'b1) begin
      `uvm_error("PHY_INT", $sformatf("Expected active=0, sticky=1 after pulse; got active=%0b, sticky=%0b",
                 rdata[BIT_PHY_INT_ACT], rdata[BIT_PHY_INT_STKY]))
    end
    if (sb_acc.get_irq() !== 1'b0) begin
      `uvm_error("PHY_INT", "IRQ asserted while reg_phy_int_en == 0")
    end

    // 3. Enable phy_int_en -> IRQ should assert immediately due to sticky bit
    axil_write(REG_PHY_CTRL_STAT, 32'hC000_0000); // phy_rst_n=1, phy_int_en=1
    sb_acc.wait_cycles(2);
    if (sb_acc.get_irq() !== 1'b1) begin
      `uvm_error("PHY_INT", "Expected IRQ == 1 when phy_int_en=1 and phy_int_sticky=1")
    end

    // 4. Write-1-to-Clear (W1C) sticky bit -> IRQ should deassert
    axil_write(REG_PHY_CTRL_STAT, 32'hC000_0001);
    sb_acc.wait_cycles(2);
    if (sb_acc.get_irq() !== 1'b0) begin
      `uvm_error("PHY_INT", "Expected IRQ == 0 after W1C of phy_int_sticky")
    end

    // 5. Enable mdio_irq_en -> trigger MDIO write and verify IRQ asserts on completion
    axil_write(REG_PHY_CTRL_STAT, 32'hA000_0000); // phy_rst_n=1, mdio_irq_en=1
    configure_ctrl(.en(1'b1), .c45_mode(1'b0), .pre_sup(1'b0), .clk_div(16'd2));
    c22_write(5'h02, 5'h04, 16'h1234);
    if (sb_acc.get_irq() !== 1'b1) begin
      `uvm_error("MDIO_IRQ", "Expected IRQ == 1 when mdio_irq_en=1 and stat_done=1")
    end

    // Starting next MDIO transaction clears stat_done -> IRQ should drop during busy
    axil_write(REG_ADDR_OP, {14'd0, MDIO_READ, 3'd0, 5'h02, 3'd0, 5'h04});
    sb_acc.wait_cycles(2);
    if (sb_acc.get_irq() !== 1'b0) begin
      `uvm_error("MDIO_IRQ", "Expected IRQ == 0 while new MDIO transaction is busy")
    end
    poll_mdio_done(rd_val, no_ack);
    if (sb_acc.get_irq() !== 1'b1) begin
      `uvm_error("MDIO_IRQ", "Expected IRQ == 1 after second MDIO transaction finished")
    end
  endtask
endclass

// ----------------------------------------------------------------------------
// Sequence 5: No-ACK Detection (Slave Disconnected -> tri1 pulls MDIO high)
// ----------------------------------------------------------------------------
class axil_mdio_no_ack_seq extends axil_mdio_base_seq;
  `uvm_object_utils(axil_mdio_no_ack_seq)

  function new(string name = "axil_mdio_no_ack_seq");
    super.new(name);
  endfunction

  virtual task body();
    logic [15:0] rd_val;
    bit          no_ack;

    configure_ctrl(.en(1'b1), .c45_mode(1'b0), .pre_sup(1'b0), .clk_div(16'd2));
    c22_read(5'h1F, 5'h00, rd_val, no_ack);

    if (no_ack !== 1'b1) begin
      `uvm_error("NO_ACK_SEQ", "Expected stat_no_ack == 1 when no PHY drives TA bit 2 low")
    end
    if (rd_val !== 16'hFFFF) begin
      `uvm_error("NO_ACK_SEQ", $sformatf("Expected 0xFFFF from pull-up bus on no-ack read, got 0x%04h", rd_val))
    end
  endtask
endclass

`endif

