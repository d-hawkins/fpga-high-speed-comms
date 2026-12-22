`ifndef GMII_AGENT_CFG_SVH
`define GMII_AGENT_CFG_SVH

class gmii_agent_cfg extends uvm_object;
  `uvm_object_utils(gmii_agent_cfg)

  gmii_mode_e   mode        = GMII_MODE_MASTER;
  bit           has_monitor = 1'b1;
  gmii_speed_e  speed       = GMII_SPEED_1000M;
  string        inst_name   = "gmii_if"; // Matches INST_NAME parameter on gmii_if
  gmii_accessor acc;

  function new(string name = "gmii_agent_cfg");
    super.new(name);
  endfunction
endclass

`endif
