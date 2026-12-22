`ifndef AXIS_SGMII_ENV_SVH
`define AXIS_SGMII_ENV_SVH

`uvm_analysis_imp_decl(_sgmii_tx_act)
`uvm_analysis_imp_decl(_sgmii_rx_exp)

class axis_sgmii_scoreboard extends axis_gmii_scoreboard;
  `uvm_component_utils(axis_sgmii_scoreboard)

  uvm_analysis_imp_sgmii_tx_act #(sgmii_seq_item, axis_sgmii_scoreboard) sgmii_tx_act_export;
  uvm_analysis_imp_sgmii_rx_exp #(sgmii_seq_item, axis_sgmii_scoreboard) sgmii_rx_exp_export;

  function new(string name = "axis_sgmii_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    sgmii_tx_act_export = new("sgmii_tx_act_export", this);
    sgmii_rx_exp_export = new("sgmii_rx_exp_export", this);
  endfunction

  local function gmii_seq_item to_gmii_item(sgmii_seq_item str);
    gmii_seq_item gtr = gmii_seq_item::type_id::create("conv_gmii");
    gtr.payload        = str.payload;
    gtr.fcs            = str.fcs;
    gtr.crc_error      = str.crc_error;
    gtr.inject_crc_err = str.inject_crc_err;
    gtr.inject_tx_er   = str.inject_tx_er;
    gtr.ipg_cycles     = str.ipg_cycles;
    return gtr;
  endfunction

  virtual function void write_sgmii_tx_act(sgmii_seq_item act_tr);
    write_gmii_tx_act(to_gmii_item(act_tr));
  endfunction

  virtual function void write_sgmii_rx_exp(sgmii_seq_item exp_tr);
    write_gmii_rx_exp(to_gmii_item(exp_tr));
  endfunction
endclass

class axis_sgmii_env extends uvm_env;
  `uvm_component_utils(axis_sgmii_env)

  axil_agent            axil_agt;
  axis_agent            s_axis_agt;
  axis_agent            m_axis_agt;
  mdio_agent            mdio_agt;
  sgmii_agent           sgmii_rx_agt;
  sgmii_agent           sgmii_tx_agt;
  axis_sgmii_scoreboard scoreboard;

  bit                   enable_an = 1'b1;
  axil_agent_cfg        axil_cfg;
  axis_agent_cfg        s_axis_cfg;
  axis_agent_cfg        m_axis_cfg;
  mdio_agent_cfg        mdio_cfg;
  sgmii_agent_cfg       sgmii_rx_cfg;
  sgmii_agent_cfg       sgmii_tx_cfg;

  function new(string name = "axis_sgmii_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    void'(uvm_config_db#(bit)::get(this, "", "ENABLE_AN", enable_an));

    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "axil_cfg", axil_cfg))
      `uvm_fatal("CFG_ERR", "Missing axil_cfg")
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "s_axis_cfg", s_axis_cfg))
      `uvm_fatal("CFG_ERR", "Missing s_axis_cfg")
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "m_axis_cfg", m_axis_cfg))
      `uvm_fatal("CFG_ERR", "Missing m_axis_cfg")
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "sgmii_rx_cfg", sgmii_rx_cfg))
      `uvm_fatal("CFG_ERR", "Missing sgmii_rx_cfg")
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "sgmii_tx_cfg", sgmii_tx_cfg))
      `uvm_fatal("CFG_ERR", "Missing sgmii_tx_cfg")

    uvm_config_db#(axil_agent_cfg)::set(this,  "axil_agt",     "cfg", axil_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this,  "s_axis_agt",   "cfg", s_axis_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this,  "m_axis_agt",   "cfg", m_axis_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "sgmii_rx_agt", "cfg", sgmii_rx_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "sgmii_tx_agt", "cfg", sgmii_tx_cfg);

    axil_agt     = axil_agent::type_id::create("axil_agt",         this);
    s_axis_agt   = axis_agent::type_id::create("s_axis_agt",       this);
    m_axis_agt   = axis_agent::type_id::create("m_axis_agt",       this);
    sgmii_rx_agt = sgmii_agent::type_id::create("sgmii_rx_agt",    this);
    sgmii_tx_agt = sgmii_agent::type_id::create("sgmii_tx_agt",    this);
    scoreboard   = axis_sgmii_scoreboard::type_id::create("scoreboard", this);

    if (enable_an) begin
      if (!uvm_config_db#(mdio_agent_cfg)::get(this, "", "mdio_cfg", mdio_cfg))
        `uvm_fatal("CFG_ERR", "Missing mdio_cfg when ENABLE_AN == 1")
      uvm_config_db#(mdio_agent_cfg)::set(this, "mdio_agt", "cfg", mdio_cfg);
      mdio_agt = mdio_agent::type_id::create("mdio_agt", this);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Path 1: S_AXIS Master -> DUT -> SGMII TX Monitor
    s_axis_agt.drv_ap.connect(scoreboard.s_axis_exp_export);
    sgmii_tx_agt.ap.connect(scoreboard.sgmii_tx_act_export);

    // Path 2: SGMII RX Master -> DUT -> M_AXIS Monitor
    sgmii_rx_agt.drv_ap.connect(scoreboard.sgmii_rx_exp_export);
    m_axis_agt.ap.connect(scoreboard.m_axis_act_export);
  endfunction
endclass

`endif
