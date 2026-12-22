`ifndef AXIS_SEQUENCES_SVH
`define AXIS_SEQUENCES_SVH

class axis_base_seq extends uvm_sequence #(axis_seq_item);
  `uvm_object_utils(axis_base_seq)

  function new(string name = "axis_base_seq");
    super.new(name);
  endfunction
endclass

// Continuous reactive slave sequence
class axis_slave_reactive_seq extends axis_base_seq;
  `uvm_object_utils(axis_slave_reactive_seq)

  int unsigned max_ready_delay = 3;

  function new(string name = "axis_slave_reactive_seq");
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

// Deterministic packet sequence for clean waveform bring-up
class axis_single_packet_seq extends axis_base_seq;
  `uvm_object_utils(axis_single_packet_seq)

  int unsigned num_beats = 4;
  logic [3:0]  pkt_id    = 4'hA;

  function new(string name = "axis_single_packet_seq");
    super.new(name);
  endfunction

  virtual task body();
    axis_seq_item req;
    for (int unsigned i = 0; i < num_beats; i++) begin
      req = axis_seq_item::type_id::create($sformatf("det_beat_%0d", i));
      start_item(req);
      req.tdata       = 64'h1111_0000_0000_0000 + i;
      req.tkeep       = '1;
      req.tstrb       = '1;
      req.tid         = pkt_id;
      req.tdest       = 4'h3;
      req.tuser       = i[7:0];
      req.tlast       = (i == num_beats - 1);
      req.idle_cycles = (i == 0) ? 1 : 2; // Deliberate TVALID bubbles between beats
      finish_item(req);
    end
  endtask
endclass

// Randomized multi-packet sequence with random TVALID bubbles
class axis_rand_packet_seq extends axis_base_seq;
  `uvm_object_utils(axis_rand_packet_seq)

  int unsigned num_packets   = 5;
  int unsigned min_beats     = 2;
  int unsigned max_beats     = 8;
  int unsigned max_idle_cycs = 4;
  int unsigned total_beats_sent = 0;

  function new(string name = "axis_rand_packet_seq");
    super.new(name);
  endfunction

  virtual task body();
    axis_seq_item req;
    int unsigned pkt_len;
    logic [3:0]  cur_tid;
    logic [3:0]  cur_tdest;

    total_beats_sent = 0;

    for (int unsigned p = 0; p < num_packets; p++) begin
      pkt_len   = $urandom_range(min_beats, max_beats);
      cur_tid   = $urandom();
      cur_tdest = $urandom();

      for (int unsigned b = 0; b < pkt_len; b++) begin
        req = axis_seq_item::type_id::create($sformatf("pkt%0d_beat%0d", p, b));
        start_item(req);
        if (!req.randomize() with {
          tkeep       == '1;
          tstrb       == '1;
          tid         == cur_tid;
          tdest       == cur_tdest;
          tlast       == (b == pkt_len - 1);
          idle_cycles inside {[0:max_idle_cycs]};
        }) begin
          `uvm_fatal("RAND_ERR", "Failed to randomize master beat item")
        end
        finish_item(req);
        total_beats_sent++;
      end
    end
  endtask
endclass

`endif
