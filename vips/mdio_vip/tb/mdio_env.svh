`ifndef MDIO_ENV_SVH
`define MDIO_ENV_SVH

class mdio_env extends uvm_env;
  `uvm_component_utils(mdio_env)

  mdio_agent      master_agent;
  mdio_agent      slave_agent;
  mdio_scoreboard scoreboard;

  mdio_agent_cfg  mst_cfg;
  mdio_agent_cfg  slv_cfg;

  function new(string name = "mdio_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mst_cfg = mdio_agent_cfg::type_id::create("mst_cfg");
    mst_cfg.mode = MDIO_MODE_MASTER;

    slv_cfg = mdio_agent_cfg::type_id::create("slv_cfg");
    slv_cfg.mode = MDIO_MODE_SLAVE;

    uvm_config_db#(mdio_agent_cfg)::set(this, "master_agent", "cfg", mst_cfg);
    uvm_config_db#(mdio_agent_cfg)::set(this, "slave_agent",  "cfg", slv_cfg);

    master_agent = mdio_agent::type_id::create("master_agent", this);
    slave_agent  = mdio_agent::type_id::create("slave_agent",  this);
    scoreboard   = mdio_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    master_agent.ap.connect(scoreboard.item_collected_export);
  endfunction
endclass

`endif
