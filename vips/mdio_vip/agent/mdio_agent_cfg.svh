`ifndef MDIO_AGENT_CFG_SVH
`define MDIO_AGENT_CFG_SVH

class mdio_agent_cfg extends uvm_object;
  `uvm_object_utils(mdio_agent_cfg)

  mdio_mode_e   mode        = MDIO_MODE_MASTER;
  bit           has_monitor = 1'b1;
  string        inst_name   = "mdio_if"; // Matches INST_NAME parameter on mdio_if
  mdio_accessor acc; // Handle to concrete accessor inside mdio_if

  function new(string name = "mdio_agent_cfg");
    super.new(name);
  endfunction
endclass

`endif
