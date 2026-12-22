`ifndef AXIS_SEQ_ITEM_SVH
`define AXIS_SEQ_ITEM_SVH

class axis_seq_item extends uvm_sequence_item;
  rand logic [`AXIS_MAX_DATA_W-1:0] tdata;
  rand logic [`AXIS_MAX_KEEP_W-1:0] tkeep;
  rand logic [`AXIS_MAX_KEEP_W-1:0] tstrb;
  rand logic                        tlast;
  rand logic [`AXIS_MAX_ID_W-1:0]   tid;
  rand logic [`AXIS_MAX_DEST_W-1:0] tdest;
  rand logic [`AXIS_MAX_USER_W-1:0] tuser;

  // Per-beat handshake timing control:
  // Master: cycles TVALID stays low before asserting for this beat
  // Slave (PER_BEAT mode): cycles TREADY stays low before accepting this beat
  rand int unsigned                 idle_cycles;

  `uvm_object_utils_begin(axis_seq_item)
    `uvm_field_int(tdata,       UVM_ALL_ON)
    `uvm_field_int(tkeep,       UVM_ALL_ON)
    `uvm_field_int(tstrb,       UVM_ALL_ON)
    `uvm_field_int(tlast,       UVM_ALL_ON)
    `uvm_field_int(tid,         UVM_ALL_ON)
    `uvm_field_int(tdest,       UVM_ALL_ON)
    `uvm_field_int(tuser,       UVM_ALL_ON)
    `uvm_field_int(idle_cycles, UVM_ALL_ON)
  `uvm_object_utils_end

  constraint c_default_timing {
    soft idle_cycles inside {[0:3]};
    soft tkeep == '1;
    soft tstrb == '1;
    soft tlast == 1'b0;
  }

  function new(string name = "axis_seq_item");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("TDATA=0x%0h TKEEP=0x%0h TLAST=%0b TID=0x%0h TDEST=0x%0h TUSER=0x%0h IDLE=%0d",
                     tdata, tkeep, tlast, tid, tdest, tuser, idle_cycles);
  endfunction
endclass

`endif
