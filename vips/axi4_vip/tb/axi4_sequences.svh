`ifndef AXI4_SEQUENCES_SVH
`define AXI4_SEQUENCES_SVH

class axi4_base_seq extends uvm_sequence #(axi4_seq_item);
  `uvm_object_utils(axi4_base_seq)

  function new(string name = "axi4_base_seq");
    super.new(name);
  endfunction

  task write_burst(
    logic [AXI4_MAX_ADDR_W-1:0] addr,
    int                         num_beats,
    axi4_burst_e                burst = AXI4_BURST_INCR,
    logic [7:0]                 strb  = 8'hFF,
    logic [63:0]                seed  = 64'h11223344_55667788
  );
    axi4_seq_item tr = axi4_seq_item::type_id::create("wr_tr");
    start_item(tr);
    tr.op         = AXI4_WRITE;
    tr.id         = 4'h1;
    tr.addr       = addr;
    tr.len        = num_beats - 1;
    tr.size       = 3'd3; // 8 bytes (64-bit)
    tr.burst      = burst;
    tr.addr_delay = 0;
    tr.beat_delay = 0;
    tr.resp_delay = 0;
    tr.allocate_beats(num_beats);
    for (int i = 0; i < num_beats; i++) begin
      tr.data[i][63:0] = seed + (i * 64'h01010101_01010101);
      tr.wstrb[i][7:0] = strb;
    end
    finish_item(tr);
  endtask

  task read_burst(
    logic [AXI4_MAX_ADDR_W-1:0] addr,
    int                         num_beats,
    axi4_burst_e                burst = AXI4_BURST_INCR,
    output axi4_seq_item        tr_out
  );
    axi4_seq_item tr = axi4_seq_item::type_id::create("rd_tr");
    start_item(tr);
    tr.op         = AXI4_READ;
    tr.id         = 4'h2;
    tr.addr       = addr;
    tr.len        = num_beats - 1;
    tr.size       = 3'd3;
    tr.burst      = burst;
    tr.addr_delay = 0;
    tr.beat_delay = 0;
    tr.resp_delay = 0;
    tr.allocate_beats(num_beats);
    finish_item(tr);
    tr_out = tr;
  endtask
endclass

class axi4_single_rw_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_single_rw_seq)

  function new(string name = "axi4_single_rw_seq");
    super.new(name);
  endfunction

  virtual task body();
    axi4_seq_item rd_tr;
    // Write & read across two distant sparse memory regions (BRAM + DDR4 base)
    write_burst(64'h0000_0000_0000_1000, 1, AXI4_BURST_INCR, 8'hFF, 64'hCAFEBABE_12345678);
    read_burst (64'h0000_0000_0000_1000, 1, AXI4_BURST_INCR, rd_tr);

    write_burst(64'h0000_0000_8000_0040, 1, AXI4_BURST_INCR, 8'hFF, 64'hDEADBEEF_87654321);
    read_burst (64'h0000_0000_8000_0040, 1, AXI4_BURST_INCR, rd_tr);
  endtask
endclass

class axi4_burst_sweep_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_burst_sweep_seq)

  function new(string name = "axi4_burst_sweep_seq");
    super.new(name);
  endfunction

  virtual task body();
    axi4_seq_item rd_tr;
    // INCR bursts of 4, 8, 16, 32 beats
    // INCR bursts of 4, 8, 16, 32 beats
    for (int i = 0; i < 4; i++) begin
      int len_beats = 4 << i;
      write_burst(64'h0000_0000_8001_0000 + (i * 64'h400), len_beats, AXI4_BURST_INCR, 8'hFF, 64'h1000_0000 + i);
      read_burst (64'h0000_0000_8001_0000 + (i * 64'h400), len_beats, AXI4_BURST_INCR, rd_tr);
    end

    // WRAP burst (4 beats = 32-byte wrap boundary, starting unaligned at +0x08)
    write_burst(64'h0000_0000_8002_0008, 4, AXI4_BURST_WRAP, 8'hFF, 64'hABCD_0001);
    read_burst (64'h0000_0000_8002_0008, 4, AXI4_BURST_WRAP, rd_tr);

    // Partial WSTRB byte-enable update
    write_burst(64'h0000_0000_8003_0000, 2, AXI4_BURST_INCR, 8'hFF, 64'hFFFF_FFFF_FFFF_FFFF);
    write_burst(64'h0000_0000_8003_0000, 2, AXI4_BURST_INCR, 8'h0F, 64'h1234_5678_9ABC_DEF0);
    read_burst (64'h0000_0000_8003_0000, 2, AXI4_BURST_INCR, rd_tr);
  endtask
endclass

class axi4_rand_burst_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_rand_burst_seq)

  function new(string name = "axi4_rand_burst_seq");
    super.new(name);
  endfunction

  virtual task body();
    axi4_seq_item rd_tr;
    for (int iter = 0; iter < 20; iter++) begin
      int beats = $urandom_range(1, 16);
      logic [63:0] base = 64'h0000_0000_8010_0000 + (iter * 64'h200);
      write_burst(base, beats, AXI4_BURST_INCR, 8'hFF, $urandom());
      read_burst (base, beats, AXI4_BURST_INCR, rd_tr);
    end

    // Verify DFT SLVERR injection window (0xDEAD_xxxx_xxxx_xxxx)
    write_burst(64'hDEAD_0000_0000_0100, 4, AXI4_BURST_INCR, 8'hFF, 64'h55AA_55AA);
    read_burst (64'hDEAD_0000_0000_0100, 4, AXI4_BURST_INCR, rd_tr);
    if (rd_tr.rresp[0] != AXI4_RESP_SLVERR) begin
      `uvm_error("ERR_INJ", $sformatf("Expected SLVERR on error address, got %s", rd_tr.rresp[0].name()))
    end
  endtask
endclass

`endif

