`ifndef AXIL_SEQUENCES_SVH
`define AXIL_SEQUENCES_SVH

// Single Write / Read / Readback sanity sequence
class axil_single_rw_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(axil_single_rw_seq)

  function new(string name = "axil_single_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    axil_seq_item req;

    // 1. Write 0xCAFE_BABE to 0x00
    req = axil_seq_item::type_id::create("wr0");
    start_item(req);
    assert(req.randomize() with {
      op == AXIL_WRITE; addr == 32'h0000_0000; data == 32'hCAFE_BABE; wstrb == 4'hF;
    });
    finish_item(req);

    // 2. Write 0x1234_5678 to 0x04
    req = axil_seq_item::type_id::create("wr1");
    start_item(req);
    assert(req.randomize() with {
      op == AXIL_WRITE; addr == 32'h0000_0004; data == 32'h1234_5678; wstrb == 4'hF;
    });
    finish_item(req);

    // 3. Read back 0x00 and 0x04
    req = axil_seq_item::type_id::create("rd0");
    start_item(req);
    assert(req.randomize() with { op == AXIL_READ; addr == 32'h0000_0000; });
    finish_item(req);

    req = axil_seq_item::type_id::create("rd1");
    start_item(req);
    assert(req.randomize() with { op == AXIL_READ; addr == 32'h0000_0004; });
    finish_item(req);

    // 4. Out-of-range read (expects DECERR + 0xDEAD_BEEF)
    req = axil_seq_item::type_id::create("rd_decerr");
    start_item(req);
    assert(req.randomize() with { op == AXIL_READ; addr == 32'h0000_0100; });
    finish_item(req);
  endtask
endclass

// Byte-strobe partial write sequence
class axil_wstrb_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(axil_wstrb_seq)

  function new(string name = "axil_wstrb_seq");
    super.new(name);
  endfunction

  virtual task body();
    axil_seq_item req;

    // Initialize word at 0x08 to 0xAABB_CCDD
    req = axil_seq_item::type_id::create("wr_init");
    start_item(req);
    assert(req.randomize() with {
      op == AXIL_WRITE; addr == 32'h0000_0008; data == 32'hAABB_CCDD; wstrb == 4'hF;
    });
    finish_item(req);

    // Update each byte lane individually and verify readback after each
    for (int b = 0; b < 4; b++) begin
      req = axil_seq_item::type_id::create($sformatf("wr_lane_%0d", b));
      start_item(req);
      assert(req.randomize() with {
        op    == AXIL_WRITE;
        addr  == 32'h0000_0008;
        data  == (32'h1122_3344 ^ (32'h0000_00FF << (b * 8)));
        wstrb == (4'b0001 << b);
      });
      finish_item(req);

      req = axil_seq_item::type_id::create($sformatf("rd_lane_%0d", b));
      start_item(req);
      assert(req.randomize() with { op == AXIL_READ; addr == 32'h0000_0008; });
      finish_item(req);
    end
  endtask
endclass

// Randomized multi-register write/read sequence with variable AW/W/B/R handshake delays
class axil_rand_rw_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(axil_rand_rw_seq)

  int unsigned num_txns = 32;

  function new(string name = "axil_rand_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    axil_seq_item req;
    for (int unsigned i = 0; i < num_txns; i++) begin
      req = axil_seq_item::type_id::create($sformatf("rand_txn_%0d", i));
      start_item(req);
      assert(req.randomize() with {
        addr[31:6] == 26'd0;
        addr[1:0]  == 2'b00;
        wstrb      inside {[4'h1:4'hF]};
        addr_delay inside {[0:3]};
        data_delay inside {[0:3]};
        resp_delay inside {[0:2]};
      });
      finish_item(req);
    end
  endtask
endclass

`endif
