`ifndef AXI4_ENV_SVH
`define AXI4_ENV_SVH

class axi4_env extends uvm_env;
  `uvm_component_utils(axi4_env)

  axi4_agent      mst_agent;
  axi4_agent      slv_agent;
  axi4_scoreboard scoreboard;

  axi4_agent_cfg  mst_cfg;
  axi4_agent_cfg  slv_cfg;

  function new(string name = "axi4_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mst_cfg = axi4_agent_cfg::type_id::create("mst_cfg");
    mst_cfg.mode        = AXI4_MODE_MASTER;
    mst_cfg.has_monitor = 1'b1;
    mst_cfg.inst_name   = "axi4_if";

    slv_cfg = axi4_agent_cfg::type_id::create("slv_cfg");
    slv_cfg.mode           = AXI4_MODE_SLAVE;
    slv_cfg.has_monitor    = 1'b0;
    slv_cfg.inst_name      = "axi4_if";
    slv_cfg.slave_err_en   = 1'b1;
    slv_cfg.slave_err_base = 64'hDEAD_0000_0000_0000;
    slv_cfg.slave_err_mask = 64'hFFFF_0000_0000_0000;
    slv_cfg.slave_err_resp = AXI4_RESP_SLVERR;

    uvm_config_db#(axi4_agent_cfg)::set(this, "mst_agent", "cfg", mst_cfg);
    uvm_config_db#(axi4_agent_cfg)::set(this, "slv_agent", "cfg", slv_cfg);

    mst_agent  = axi4_agent::type_id::create("mst_agent", this);
    slv_agent  = axi4_agent::type_id::create("slv_agent", this);
    scoreboard = axi4_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    mst_agent.ap.connect(scoreboard.ap_imp);
    scoreboard.acc = slv_cfg.acc;
  endfunction
endclass

`endif

