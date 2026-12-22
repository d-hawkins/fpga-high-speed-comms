`ifndef GMII_ACCESSOR_SVH
`define GMII_ACCESSOR_SVH

virtual class gmii_accessor extends uvm_object;
  function new(string name = "gmii_accessor");
    super.new(name);
  endfunction

  pure virtual function string get_inst_name();
  pure virtual task reset_bus();
  pure virtual task send_frame(gmii_seq_item tr, gmii_speed_e speed);
  pure virtual task monitor_frame(output gmii_seq_item tr, input gmii_speed_e speed);
endclass

`endif
