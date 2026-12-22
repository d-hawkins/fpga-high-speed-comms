`ifndef GMII_SEQUENCES_SVH
`define GMII_SEQUENCES_SVH

class gmii_base_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(gmii_base_seq)

  function new(string name = "gmii_base_seq");
    super.new(name);
  endfunction
endclass

// Deterministic single Ethernet frame sequence for bring-up
class gmii_single_frame_seq extends gmii_base_seq;
  `uvm_object_utils(gmii_single_frame_seq)

  int unsigned payload_len = 64;

  function new(string name = "gmii_single_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req = gmii_seq_item::type_id::create("single_frame");
    start_item(req);
    req.payload.delete();
    for (int unsigned i = 0; i < payload_len; i++) begin
      req.payload.push_back(8'hA0 + i[7:0]);
    end
    req.ipg_cycles     = 12;
    req.inject_crc_err = 1'b0;
    req.inject_tx_er   = 1'b0;
    finish_item(req);
  endtask
endclass

// Randomized multi-frame sequence (variable lengths + random IPGs)
class gmii_rand_frame_seq extends gmii_base_seq;
  `uvm_object_utils(gmii_rand_frame_seq)

  int unsigned num_frames = 10;

  function new(string name = "gmii_rand_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    gmii_seq_item req;
    for (int unsigned i = 0; i < num_frames; i++) begin
      req = gmii_seq_item::type_id::create($sformatf("rand_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
	    payload.size() >= 46;
	    payload.size() <= 256;
	    ipg_cycles     inside {[12:20]};
	    inject_crc_err == 1'b0;
	    inject_tx_er   == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize gmii_seq_item")
      end
      finish_item(req);
    end
  endtask
endclass

`endif
