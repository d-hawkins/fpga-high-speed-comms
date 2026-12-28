`ifndef AXI4_SEQ_ITEM_SVH
`define AXI4_SEQ_ITEM_SVH

class axi4_seq_item extends uvm_sequence_item;
  rand axi4_op_e                          op;
  rand logic [AXI4_MAX_ID_W-1:0]          id;
  rand logic [AXI4_MAX_ADDR_W-1:0]        addr;
  rand logic [7:0]                        len;       // Beats - 1 (0..255)
  rand logic [2:0]                        size;      // Bytes/beat = 2^size
  rand axi4_burst_e                       burst;
  rand logic [2:0]                        prot;
  rand logic [3:0]                        cache;

  // Per-beat payload arrays (sized to len + 1)
  rand logic [AXI4_MAX_DATA_W-1:0]        data[];
  rand logic [(AXI4_MAX_DATA_W/8)-1:0]    wstrb[];
  axi4_resp_e                             bresp;
  axi4_resp_e                             rresp[];

  // Handshake timing controls
  rand int unsigned                       addr_delay;
  rand int unsigned                       beat_delay;
  rand int unsigned                       resp_delay;

  constraint c_default {
    soft id         == '0;
    soft burst      == AXI4_BURST_INCR;
    soft prot       == 3'b000;
    soft cache      == 4'b0011;
    soft len        inside {[0:15]};
    soft size       == 3'd3; // 8 bytes (64-bit) default
    data.size()     == len + 1;
    wstrb.size()    == len + 1;
    foreach (wstrb[i]) {
      soft wstrb[i] == '1;
    }
    soft addr_delay inside {[0:2]};
    soft beat_delay inside {[0:1]};
    soft resp_delay inside {[0:2]};
  }

  `uvm_object_utils_begin(axi4_seq_item)
    `uvm_field_enum(axi4_op_e,    op,         UVM_ALL_ON)
    `uvm_field_int(id,                        UVM_ALL_ON)
    `uvm_field_int(addr,                      UVM_ALL_ON)
    `uvm_field_int(len,                       UVM_ALL_ON)
    `uvm_field_int(size,                      UVM_ALL_ON)
    `uvm_field_enum(axi4_burst_e, burst,      UVM_ALL_ON)
    `uvm_field_int(prot,                      UVM_ALL_ON)
    `uvm_field_int(cache,                     UVM_ALL_ON)
    `uvm_field_array_int(data,                UVM_ALL_ON)
    `uvm_field_array_int(wstrb,               UVM_ALL_ON)
    `uvm_field_enum(axi4_resp_e,  bresp,      UVM_ALL_ON)
    `uvm_field_array_enum(axi4_resp_e, rresp, UVM_ALL_ON)
    `uvm_field_int(addr_delay,                UVM_ALL_ON)
    `uvm_field_int(beat_delay,                UVM_ALL_ON)
    `uvm_field_int(resp_delay,                UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axi4_seq_item");
    super.new(name);
  endfunction

  function void allocate_beats(int num_beats);
    data  = new[num_beats];
    wstrb = new[num_beats];
    rresp = new[num_beats];
    for (int i = 0; i < num_beats; i++) begin
      data[i]  = '0;
      wstrb[i] = '1;
      rresp[i] = AXI4_RESP_OKAY;
    end
    bresp = AXI4_RESP_OKAY;
  endfunction

  virtual function string convert2string();
    logic [AXI4_MAX_DATA_W-1:0] d0;
    axi4_resp_e r0;
    d0 = (data.size() > 0) ? data[0] : '0;
    r0 = (op == AXI4_WRITE) ? bresp : ((rresp.size() > 0) ? rresp[0] : AXI4_RESP_OKAY);
    return $sformatf("%s id=0x%0h addr=0x%016h len=%0d size=%0d burst=%s d[0]=0x%0h resp=%s",
                     op.name(), id, addr, len, size, burst.name(), d0, r0.name());
  endfunction
endclass

`endif
