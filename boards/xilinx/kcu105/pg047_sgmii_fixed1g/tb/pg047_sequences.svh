`ifndef PG047_SEQUENCES_SVH
`define PG047_SEQUENCES_SVH

// Randomized SGMII -> GMII traffic sequence (1000 Mbps Fixed-Speed)
class pg047_sgmii_traffic_seq extends uvm_sequence #(sgmii_seq_item);
  `uvm_object_utils(pg047_sgmii_traffic_seq)

  int unsigned num_frames = 8;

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

// Randomized GMII -> SGMII traffic sequence (1000 Mbps Fixed-Speed)
class pg047_gmii_traffic_seq extends uvm_sequence #(gmii_seq_item);
  `uvm_object_utils(pg047_gmii_traffic_seq)

  int unsigned num_frames = 8;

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
