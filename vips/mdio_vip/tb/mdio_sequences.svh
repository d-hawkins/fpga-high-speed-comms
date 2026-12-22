`ifndef MDIO_SEQUENCES_SVH
`define MDIO_SEQUENCES_SVH

// -----------------------------------------------------------------------------
// Reactive Slave Sequence (Services incoming frames forever)
// -----------------------------------------------------------------------------
class mdio_slave_reactive_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_slave_reactive_seq)

  function new(string name = "mdio_slave_reactive_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item req;
    forever begin
      req = mdio_seq_item::type_id::create("slv_req");
      start_item(req);
      finish_item(req);
    end
  endtask
endclass

// -----------------------------------------------------------------------------
// 1. Single Deterministic Clause 22 Write + Read Sequence (For Waveform Debug)
// -----------------------------------------------------------------------------
class mdio_c22_single_wr_rd_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_c22_single_wr_rd_seq)

  logic [4:0]  phy_addr = 5'h01;
  logic [4:0]  reg_addr = 5'h02;
  logic [15:0] wr_data  = 16'hA55A;

  function new(string name = "mdio_c22_single_wr_rd_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item req;

    // Single Write
    req = mdio_seq_item::type_id::create("c22_single_wr");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_22;
      op           == MDIO_WRITE;
      phy_addr     == local::phy_addr;
      reg_dev_addr == local::reg_addr;
      data         == local::wr_data;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C22 single write")
    finish_item(req);

    // Single Readback
    req = mdio_seq_item::type_id::create("c22_single_rd");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_22;
      op           == MDIO_READ;
      phy_addr     == local::phy_addr;
      reg_dev_addr == local::reg_addr;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C22 single read")
    finish_item(req);
  endtask
endclass

// -----------------------------------------------------------------------------
// 2. Single Deterministic Clause 45 Write + Read Sequence (For Waveform Debug)
// -----------------------------------------------------------------------------
class mdio_c45_single_wr_rd_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_c45_single_wr_rd_seq)

  logic [4:0]  prt_addr = 5'h03;
  logic [4:0]  dev_addr = 5'h01;
  logic [15:0] reg_addr = 16'h1234;
  logic [15:0] wr_data  = 16'h5AA5;

  function new(string name = "mdio_c45_single_wr_rd_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item req;

    // Step 1: C45 Address Frame for Write
    req = mdio_seq_item::type_id::create("c45_single_addr_wr");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_45;
      op           == MDIO_C45_ADDR;
      phy_addr     == local::prt_addr;
      reg_dev_addr == local::dev_addr;
      data         == local::reg_addr;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 single addr")
    finish_item(req);

    // Step 2: C45 Write Frame
    req = mdio_seq_item::type_id::create("c45_single_wr");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_45;
      op           == MDIO_WRITE;
      phy_addr     == local::prt_addr;
      reg_dev_addr == local::dev_addr;
      data         == local::wr_data;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 single write")
    finish_item(req);

    // Step 3: C45 Address Frame for Readback
    req = mdio_seq_item::type_id::create("c45_single_addr_rd");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_45;
      op           == MDIO_C45_ADDR;
      phy_addr     == local::prt_addr;
      reg_dev_addr == local::dev_addr;
      data         == local::reg_addr;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 single read addr")
    finish_item(req);

    // Step 4: C45 Read Frame
    req = mdio_seq_item::type_id::create("c45_single_rd");
    start_item(req);
    if (!req.randomize() with {
      clause       == MDIO_CLAUSE_45;
      op           == MDIO_READ;
      phy_addr     == local::prt_addr;
      reg_dev_addr == local::dev_addr;
    }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 single read")
    finish_item(req);
  endtask
endclass

// -----------------------------------------------------------------------------
// 3. Random Clause 22 Multi-Register Write-Then-Read Sequence
// -----------------------------------------------------------------------------
class mdio_c22_rand_wr_rd_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_c22_rand_wr_rd_seq)

  rand int unsigned num_regs = 10;
  logic [4:0]  phy_list[$];
  logic [4:0]  reg_list[$];

  function new(string name = "mdio_c22_rand_wr_rd_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item req;

    // 1. Write random values to multiple {PHY, REG} locations
    repeat (num_regs) begin
      req = mdio_seq_item::type_id::create("c22_wr");
      start_item(req);
      if (!req.randomize() with {
        clause == MDIO_CLAUSE_22;
        op     == MDIO_WRITE;
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C22 write")
      finish_item(req);

      phy_list.push_back(req.phy_addr);
      reg_list.push_back(req.reg_dev_addr);
    end

    // 2. Read back from each written register
    foreach (phy_list[i]) begin
      req = mdio_seq_item::type_id::create("c22_rd");
      start_item(req);
      if (!req.randomize() with {
        clause       == MDIO_CLAUSE_22;
        op           == MDIO_READ;
        phy_addr     == phy_list[i];
        reg_dev_addr == reg_list[i];
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C22 read")
      finish_item(req);
    end
  endtask
endclass

// -----------------------------------------------------------------------------
// 4. Random Clause 45 Multi-Register Write-Then-Read Sequence
// -----------------------------------------------------------------------------
class mdio_c45_rand_wr_rd_seq extends uvm_sequence #(mdio_seq_item);
  `uvm_object_utils(mdio_c45_rand_wr_rd_seq)

  rand int unsigned num_regs = 10;
  logic [4:0]  prt_list[$];
  logic [4:0]  dev_list[$];
  logic [15:0] addr_list[$];

  function new(string name = "mdio_c45_rand_wr_rd_seq");
    super.new(name);
  endfunction

  virtual task body();
    mdio_seq_item req;
    logic [4:0]  prt;
    logic [4:0]  dev;
    logic [15:0] addr;

    // 1. Send C45 Address frame followed by C45 Write frame
    repeat (num_regs) begin
      prt  = $urandom_range(0, 31);
      dev  = $urandom_range(0, 31);
      addr = $urandom();

      req = mdio_seq_item::type_id::create("c45_addr_wr");
      start_item(req);
      if (!req.randomize() with {
        clause       == MDIO_CLAUSE_45;
        op           == MDIO_C45_ADDR;
        phy_addr     == prt;
        reg_dev_addr == dev;
        data         == addr;
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 addr")
      finish_item(req);

      req = mdio_seq_item::type_id::create("c45_wr");
      start_item(req);
      if (!req.randomize() with {
        clause       == MDIO_CLAUSE_45;
        op           == MDIO_WRITE;
        phy_addr     == prt;
        reg_dev_addr == dev;
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 write")
      finish_item(req);

      prt_list.push_back(prt);
      dev_list.push_back(dev);
      addr_list.push_back(addr);
    end

    // 2. Read back each location (C45 Address frame + C45 Read frame)
    foreach (prt_list[i]) begin
      req = mdio_seq_item::type_id::create("c45_addr_rd");
      start_item(req);
      if (!req.randomize() with {
        clause       == MDIO_CLAUSE_45;
        op           == MDIO_C45_ADDR;
        phy_addr     == prt_list[i];
        reg_dev_addr == dev_list[i];
        data         == addr_list[i];
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 read addr")
      finish_item(req);

      req = mdio_seq_item::type_id::create("c45_rd");
      start_item(req);
      if (!req.randomize() with {
        clause       == MDIO_CLAUSE_45;
        op           == MDIO_READ;
        phy_addr     == prt_list[i];
        reg_dev_addr == dev_list[i];
      }) `uvm_fatal("RAND_ERR", "Randomization failed for C45 read")
      finish_item(req);
    end
  endtask
endclass

`endif
