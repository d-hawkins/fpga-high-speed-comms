`ifndef SGMII_SEQUENCES_SVH
`define SGMII_SEQUENCES_SVH

class sgmii_base_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(sgmii_base_seq)

  function new(string name = "sgmii_base_seq");
    super.new(name);
  endfunction
endclass

class sgmii_single_frame_seq extends sgmii_base_seq;
  `uvm_object_utils(sgmii_single_frame_seq)

  int unsigned payload_len = 64;

  function new(string name = "sgmii_single_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req = sgmii_seq_item::type_id::create("single_frame");
    start_item(req);
    req.payload.delete();
    for (int unsigned i = 0; i < payload_len; i++) begin
      req.payload.push_back(8'hC0 + i[7:0]);
    end
    req.ipg_cycles     = 12;
    req.inject_crc_err = 1'b0;
    finish_item(req);
  endtask
endclass

class sgmii_rand_frame_seq extends sgmii_base_seq;
  `uvm_object_utils(sgmii_rand_frame_seq)

  int unsigned num_frames = 8;

  function new(string name = "sgmii_rand_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    sgmii_seq_item req;
    for (int unsigned i = 0; i < num_frames; i++) begin
      req = sgmii_seq_item::type_id::create($sformatf("rand_frame_%0d", i));
      start_item(req);
      if (!req.randomize() with {
        payload.size() >= 46;
        payload.size() <= 160;
        ipg_cycles     inside {[12:20]};
        inject_crc_err == 1'b0;
      }) begin
        `uvm_fatal("RAND_ERR", "Failed to randomize sgmii_seq_item")
      end
      finish_item(req);
    end
  endtask
endclass

`endif