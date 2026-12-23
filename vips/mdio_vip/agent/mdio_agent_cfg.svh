`ifndef MDIO_AGENT_CFG_SVH
`define MDIO_AGENT_CFG_SVH

class mdio_agent_cfg extends uvm_object;
  mdio_mode_e   mode          = MDIO_MODE_MASTER;
  bit           has_monitor   = 1'b1;
  string        inst_name     = "mdio_if";     // Matches INST_NAME parameter on mdio_if
  bit [31:0]    phy_addr_mask = 32'hFFFF_FFFF; // Bit[N]=1 -> slave responds to PHY/PRTAD N
  mdio_accessor acc; // Handle to concrete accessor inside mdio_if

  `uvm_object_utils_begin(mdio_agent_cfg)
    `uvm_field_enum(mdio_mode_e, mode,          UVM_ALL_ON)
    `uvm_field_int(has_monitor,                 UVM_ALL_ON)
    `uvm_field_string(inst_name,                UVM_ALL_ON)
    `uvm_field_int(phy_addr_mask,               UVM_ALL_ON)
    `uvm_field_object(acc,                      UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "mdio_agent_cfg");
    super.new(name);
  endfunction
endclass

`endif
