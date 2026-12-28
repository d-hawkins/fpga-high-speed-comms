`ifndef AXI4_ACCESSOR_SVH
`define AXI4_ACCESSOR_SVH

class axi4_accessor extends uvm_object;
  `uvm_object_utils(axi4_accessor)

  function new(string name = "axi4_accessor");
    super.new(name);
  endfunction

  virtual function string get_inst_name();
    return "";
  endfunction

  virtual function int get_addr_width();
    return AXI4_MAX_ADDR_W;
  endfunction

  virtual function int get_data_width();
    return AXI4_MAX_DATA_W;
  endfunction

  virtual function int get_id_width();
    return AXI4_MAX_ID_W;
  endfunction

  virtual task reset_master();
    `uvm_fatal("NO_IMP", "reset_master() not implemented in axi4_accessor")
  endtask

  virtual task reset_slave();
    `uvm_fatal("NO_IMP", "reset_slave() not implemented in axi4_accessor")
  endtask

  virtual task drive_txn(axi4_seq_item tr);
    `uvm_fatal("NO_IMP", "drive_txn() not implemented in axi4_accessor")
  endtask

  // Reactive Slave responder (serves reads/writes from sparse byte memory + optional error range)
  virtual task run_slave(
    bit                         err_en    = 1'b0,
    logic [AXI4_MAX_ADDR_W-1:0] err_base  = '0,
    logic [AXI4_MAX_ADDR_W-1:0] err_mask  = '0,
    axi4_resp_e                 err_resp  = AXI4_RESP_SLVERR,
    int unsigned                resp_lat  = 1
  );
    `uvm_fatal("NO_IMP", "run_slave() not implemented in axi4_accessor")
  endtask

  virtual task monitor_txn(output axi4_seq_item tr);
    `uvm_fatal("NO_IMP", "monitor_txn() not implemented in axi4_accessor")
  endtask

  // Direct backdoor memory helpers for Slave-mode scoreboarding / preloading
  virtual function void write_mem_byte(logic [AXI4_MAX_ADDR_W-1:0] addr, byte val);
  endfunction

  virtual function byte read_mem_byte(logic [AXI4_MAX_ADDR_W-1:0] addr);
    return 8'h00;
  endfunction
endclass

`endif
