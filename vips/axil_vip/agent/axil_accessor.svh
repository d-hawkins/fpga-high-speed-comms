`ifndef AXIL_ACCESSOR_SVH
`define AXIL_ACCESSOR_SVH

class axil_accessor extends uvm_object;
  `uvm_object_utils(axil_accessor)

  function new(string name = "axil_accessor");
    super.new(name);
  endfunction

  virtual function string get_inst_name();
    return "";
  endfunction

  virtual function int get_addr_width();
    return AXIL_MAX_ADDR_W;
  endfunction

  virtual function int get_data_width();
    return AXIL_MAX_DATA_W;
  endfunction

  virtual task reset_master();
    `uvm_fatal("NO_IMP", "reset_master() not implemented in axil_accessor")
  endtask

  virtual task drive_txn(axil_seq_item tr);
    `uvm_fatal("NO_IMP", "drive_txn() not implemented in axil_accessor")
  endtask

  virtual task monitor_txn(output axil_seq_item tr);
    `uvm_fatal("NO_IMP", "monitor_txn() not implemented in axil_accessor")
  endtask
endclass

`endif

