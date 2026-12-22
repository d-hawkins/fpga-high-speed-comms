`ifndef AXIS_GMII_ENV_SVH
`define AXIS_GMII_ENV_SVH

class axis_gmii_env extends uvm_env;
  `uvm_component_utils(axis_gmii_env)

  axil_agent           axil_agt;
  axis_agent           s_axis_agt;
  axis_agent           m_axis_agt;
  gmii_agent           gmii_rx_agt;
  gmii_agent           gmii_tx_agt;
  axis_gmii_scoreboard scoreboard;

  axil_agent_cfg       axil_cfg;
  axis_agent_cfg       s_axis_cfg;
  axis_agent_cfg       m_axis_cfg;
  gmii_agent_cfg       gmii_rx_cfg;
  gmii_agent_cfg       gmii_tx_cfg;

  function new(string name = "axis_gmii_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "axil_cfg", axil_cfg))
      `uvm_fatal("CFG_ERR", "Missing axil_cfg")
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "s_axis_cfg", s_axis_cfg))
      `uvm_fatal("CFG_ERR", "Missing s_axis_cfg")
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "m_axis_cfg", m_axis_cfg))
      `uvm_fatal("CFG_ERR", "Missing m_axis_cfg")
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "gmii_rx_cfg", gmii_rx_cfg))
      `uvm_fatal("CFG_ERR", "Missing gmii_rx_cfg")
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "gmii_tx_cfg", gmii_tx_cfg))
      `uvm_fatal("CFG_ERR", "Missing gmii_tx_cfg")

    uvm_config_db#(axil_agent_cfg)::set(this, "axil_agt",    "cfg", axil_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "s_axis_agt",  "cfg", s_axis_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "m_axis_agt",  "cfg", m_axis_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "gmii_rx_agt", "cfg", gmii_rx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "gmii_tx_agt", "cfg", gmii_tx_cfg);

    axil_agt    = axil_agent::type_id::create("axil_agt",         this);
    s_axis_agt  = axis_agent::type_id::create("s_axis_agt",       this);
    m_axis_agt  = axis_agent::type_id::create("m_axis_agt",       this);
    gmii_rx_agt = gmii_agent::type_id::create("gmii_rx_agt",      this);
    gmii_tx_agt = gmii_agent::type_id::create("gmii_tx_agt",      this);
    scoreboard  = axis_gmii_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Path 1: S_AXIS Master -> DUT -> GMII TX Monitor
    s_axis_agt.drv_ap.connect(scoreboard.s_axis_exp_export);
    gmii_tx_agt.ap.connect(scoreboard.gmii_tx_act_export);

    // Path 2: GMII RX Master -> DUT -> M_AXIS Monitor
    gmii_rx_agt.drv_ap.connect(scoreboard.gmii_rx_exp_export);
    m_axis_agt.ap.connect(scoreboard.m_axis_act_export);
  endfunction
endclass

`endif
