`ifndef AXIS_ACCESSOR_SVH
`define AXIS_ACCESSOR_SVH

virtual class axis_accessor extends uvm_object;
  function new(string name = "axis_accessor");
    super.new(name);
  endfunction

  pure virtual function string get_inst_name();

  // Parameter query methods so unparameterized UVM classes know bus widths
  pure virtual function int get_data_width();
  pure virtual function int get_id_width();
  pure virtual function int get_dest_width();
  pure virtual function int get_user_width();

  // Transaction-level BFM API
  pure virtual task reset_master();
  pure virtual task reset_slave();
  pure virtual task drive_master_beat(axis_seq_item tr, axis_idle_mode_e idle_mode);
  pure virtual task drive_slave_beat(axis_seq_item tr, axis_tready_mode_e rdy_mode, int unsigned rdy_high_pct);
  pure virtual task monitor_beat(output axis_seq_item tr);
endclass

`endif
