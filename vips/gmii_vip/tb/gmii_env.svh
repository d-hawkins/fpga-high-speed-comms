`ifndef GMII_ENV_SVH
`define GMII_ENV_SVH

class gmii_env extends uvm_env;
  `uvm_component_utils(gmii_env)

  gmii_agent      master_agent;
  gmii_agent      monitor_agent;
  gmii_scoreboard scoreboard;

  gmii_agent_cfg  mst_cfg;
  gmii_agent_cfg  mon_cfg;

  function new(string name = "gmii_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "mst_cfg", mst_cfg)) begin
      mst_cfg = gmii_agent_cfg::type_id::create("mst_cfg");
      mst_cfg.mode      = GMII_MODE_MASTER;
      mst_cfg.speed     = GMII_SPEED_1000M;
      mst_cfg.inst_name = "gmii_loopback_if";
    end

    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "mon_cfg", mon_cfg)) begin
      mon_cfg = gmii_agent_cfg::type_id::create("mon_cfg");
      mon_cfg.mode      = GMII_MODE_MONITOR;
      mon_cfg.speed     = GMII_SPEED_1000M;
      mon_cfg.inst_name = "gmii_loopback_if";
    end

    uvm_config_db#(gmii_agent_cfg)::set(this, "master_agent",  "cfg", mst_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "monitor_agent", "cfg", mon_cfg);

    master_agent  = gmii_agent::type_id::create("master_agent",  this);
    monitor_agent = gmii_agent::type_id::create("monitor_agent", this);
    scoreboard    = gmii_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    master_agent.drv_ap.connect(scoreboard.exp_export);
    monitor_agent.ap.connect(scoreboard.act_export);
  endfunction
endclass

`endif
