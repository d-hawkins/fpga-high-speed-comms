`ifndef PG047_ENV_SVH
`define PG047_ENV_SVH

class pg047_env extends uvm_env;
  `uvm_component_utils(pg047_env)

  mdio_agent       mdio_agt;
  sgmii_agent      sgmii_rx_agt; // Master driving PG047 rxp/rxn
  sgmii_agent      sgmii_tx_agt; // Monitor sampling PG047 txp/txn
  gmii_agent       gmii_tx_agt;  // Master driving PG047 gmii_txd/en/er
  gmii_agent       gmii_rx_agt;  // Monitor sampling PG047 gmii_rxd/dv/er
  pg047_scoreboard scoreboard;

  mdio_agent_cfg   mdio_cfg;
  sgmii_agent_cfg  sgmii_rx_cfg;
  sgmii_agent_cfg  sgmii_tx_cfg;
  gmii_agent_cfg   gmii_tx_cfg;
  gmii_agent_cfg   gmii_rx_cfg;

  function new(string name = "pg047_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(mdio_agent_cfg)::get(this, "", "mdio_cfg", mdio_cfg))
      `uvm_fatal("CFG_ERR", "Missing mdio_cfg")
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "sgmii_rx_cfg", sgmii_rx_cfg))
      `uvm_fatal("CFG_ERR", "Missing sgmii_rx_cfg")
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "sgmii_tx_cfg", sgmii_tx_cfg))
      `uvm_fatal("CFG_ERR", "Missing sgmii_tx_cfg")
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "gmii_tx_cfg", gmii_tx_cfg))
      `uvm_fatal("CFG_ERR", "Missing gmii_tx_cfg")
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "gmii_rx_cfg", gmii_rx_cfg))
      `uvm_fatal("CFG_ERR", "Missing gmii_rx_cfg")

    uvm_config_db#(mdio_agent_cfg)::set(this,  "mdio_agt",     "cfg", mdio_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "sgmii_rx_agt", "cfg", sgmii_rx_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "sgmii_tx_agt", "cfg", sgmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "gmii_tx_agt",  "cfg", gmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "gmii_rx_agt",  "cfg", gmii_rx_cfg);

    mdio_agt     = mdio_agent::type_id::create("mdio_agt",         this);
    sgmii_rx_agt = sgmii_agent::type_id::create("sgmii_rx_agt",    this);
    sgmii_tx_agt = sgmii_agent::type_id::create("sgmii_tx_agt",    this);
    gmii_tx_agt  = gmii_agent::type_id::create("gmii_tx_agt",      this);
    gmii_rx_agt  = gmii_agent::type_id::create("gmii_rx_agt",      this);
    scoreboard   = pg047_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Path 1: SGMII RX Master -> PG047 -> GMII RX Monitor
    sgmii_rx_agt.drv_ap.connect(scoreboard.sgmii_exp_export);
    gmii_rx_agt.ap.connect(scoreboard.gmii_act_export);

    // Path 2: GMII TX Master -> PG047 -> SGMII TX Monitor
    gmii_tx_agt.drv_ap.connect(scoreboard.gmii_exp_export);
    sgmii_tx_agt.ap.connect(scoreboard.sgmii_act_export);
  endfunction
endclass

`endif
