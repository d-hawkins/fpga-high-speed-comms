`ifndef AXIL_ENV_SVH
`define AXIL_ENV_SVH

class axil_env extends uvm_env;
  `uvm_component_utils(axil_env)

  axil_agent      agt;
  axil_scoreboard scoreboard;
  axil_agent_cfg  cfg;

  function new(string name = "axil_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("CFG_ERR", "axil_env missing cfg")
    uvm_config_db#(axil_agent_cfg)::set(this, "agt", "cfg", cfg);
    agt        = axil_agent::type_id::create("agt", this);
    scoreboard = axil_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agt.ap.connect(scoreboard.item_export);
  endfunction
endclass

`endif
