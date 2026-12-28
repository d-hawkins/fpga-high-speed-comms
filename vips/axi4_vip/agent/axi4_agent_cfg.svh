`ifndef AXI4_AGENT_CFG_SVH
`define AXI4_AGENT_CFG_SVH

class axi4_agent_cfg extends uvm_object;
  axi4_mode_e                 mode            = AXI4_MODE_MASTER;
  bit                         has_monitor     = 1'b1;
  string                      inst_name       = "axi4_if";
  int                         addr_width      = 32;
  int                         data_width      = 64;
  int                         id_width        = 4;

  // Slave-mode DFT error injection & latency controls
  bit                         slave_err_en    = 1'b0;
  logic [AXI4_MAX_ADDR_W-1:0] slave_err_base  = '0;
  logic [AXI4_MAX_ADDR_W-1:0] slave_err_mask  = '0;
  axi4_resp_e                 slave_err_resp  = AXI4_RESP_SLVERR;
  int unsigned                slave_resp_lat  = 1;

  axi4_accessor               acc;

  `uvm_object_utils_begin(axi4_agent_cfg)
    `uvm_field_enum(axi4_mode_e, mode,           UVM_ALL_ON)
    `uvm_field_int(has_monitor,                  UVM_ALL_ON)
    `uvm_field_string(inst_name,                 UVM_ALL_ON)
    `uvm_field_int(addr_width,                   UVM_ALL_ON)
    `uvm_field_int(data_width,                   UVM_ALL_ON)
    `uvm_field_int(id_width,                     UVM_ALL_ON)
    `uvm_field_int(slave_err_en,                 UVM_ALL_ON)
    `uvm_field_int(slave_err_base,               UVM_ALL_ON)
    `uvm_field_int(slave_err_mask,               UVM_ALL_ON)
    `uvm_field_enum(axi4_resp_e, slave_err_resp, UVM_ALL_ON)
    `uvm_field_int(slave_resp_lat,               UVM_ALL_ON)
    `uvm_field_object(acc,                       UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axi4_agent_cfg");
    super.new(name);
  endfunction

  function void sync_widths_from_accessor();
    if (acc != null) begin
      addr_width = acc.get_addr_width();
      data_width = acc.get_data_width();
      id_width   = acc.get_id_width();
    end
  endfunction
endclass

`endif
