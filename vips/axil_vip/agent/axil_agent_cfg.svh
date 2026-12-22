`ifndef AXIL_AGENT_CFG_SVH
`define AXIL_AGENT_CFG_SVH

class axil_agent_cfg extends uvm_object;
  axil_mode_e   mode        = AXIL_MODE_MASTER;
  bit           has_monitor = 1'b1;
  string        inst_name   = "axil_if";
  int           addr_width  = 32;
  int           data_width  = 32;
  axil_accessor acc;

  `uvm_object_utils_begin(axil_agent_cfg)
    `uvm_field_enum(axil_mode_e, mode,        UVM_ALL_ON)
    `uvm_field_int(has_monitor,               UVM_ALL_ON)
    `uvm_field_string(inst_name,              UVM_ALL_ON)
    `uvm_field_int(addr_width,                UVM_ALL_ON)
    `uvm_field_int(data_width,                UVM_ALL_ON)
    `uvm_field_object(acc,                    UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axil_agent_cfg");
    super.new(name);
  endfunction

  function void sync_widths_from_accessor();
    if (acc != null) begin
      addr_width = acc.get_addr_width();
      data_width = acc.get_data_width();
    end
  endfunction
endclass

`endif

