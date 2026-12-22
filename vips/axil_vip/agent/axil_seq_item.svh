`ifndef AXIL_SEQ_ITEM_SVH
`define AXIL_SEQ_ITEM_SVH

class axil_seq_item extends uvm_sequence_item;
  rand axil_op_e                       op;
  rand logic [`AXIL_MAX_ADDR_W-1:0]    addr;
  rand logic [`AXIL_MAX_DATA_W-1:0]    data;
  rand logic [(`AXIL_MAX_DATA_W/8)-1:0] wstrb;
  rand logic [2:0]                     prot;
  axil_resp_e                          resp;

  // Handshake timing controls (cycles before asserting valid/ready)
  rand int unsigned                    addr_delay;
  rand int unsigned                    data_delay;
  rand int unsigned                    resp_delay;

  constraint c_default {
    soft prot       == 3'b000;
    soft wstrb      == '1;
    soft addr_delay inside {[0:2]};
    soft data_delay inside {[0:2]};
    soft resp_delay inside {[0:2]};
  }

  `uvm_object_utils_begin(axil_seq_item)
    `uvm_field_enum(axil_op_e,   op,         UVM_ALL_ON)
    `uvm_field_int(addr,                     UVM_ALL_ON)
    `uvm_field_int(data,                     UVM_ALL_ON)
    `uvm_field_int(wstrb,                    UVM_ALL_ON)
    `uvm_field_int(prot,                     UVM_ALL_ON)
    `uvm_field_enum(axil_resp_e, resp,       UVM_ALL_ON)
    `uvm_field_int(addr_delay,               UVM_ALL_ON)
    `uvm_field_int(data_delay,               UVM_ALL_ON)
    `uvm_field_int(resp_delay,               UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axil_seq_item");
    super.new(name);
  endfunction

  virtual function string convert2string();
    return $sformatf("%s addr=0x%08h data=0x%08h wstrb=0x%0h resp=%s",
                     op.name(), addr, data, wstrb, resp.name());
  endfunction
endclass

`endif

