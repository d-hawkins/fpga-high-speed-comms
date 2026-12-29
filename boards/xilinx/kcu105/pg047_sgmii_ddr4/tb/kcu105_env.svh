`ifndef KCU105_ENV_SVH
`define KCU105_ENV_SVH

class kcu105_env extends uvm_env;
  `uvm_component_utils(kcu105_env)

  xil_axi_agent #(system_u2_vip_0_passthrough_t) axi_agent;
  mdio_agent                                     mdio_slv_agent;
  sgmii_agent                                    sgmii_rx_agent;
  sgmii_agent                                    sgmii_tx_agent;
  kcu105_scoreboard                              scb;

  mdio_agent_cfg                                 mdio_cfg;
  sgmii_agent_cfg                                sgmii_rx_cfg;
  sgmii_agent_cfg                                sgmii_tx_cfg;
  bit                                            enable_an = 1'b1;

  function new(string name = "kcu105_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    void'(uvm_config_db #(bit)::get(this, "", "enable_an", enable_an));

    axi_agent = xil_axi_agent #(system_u2_vip_0_passthrough_t)::type_id::create("axi_agent", this);

    mdio_cfg = mdio_agent_cfg::type_id::create("mdio_cfg");
    mdio_cfg.mode          = MDIO_MODE_SLAVE;
    mdio_cfg.inst_name     = "mdio_if";
    mdio_cfg.phy_addr_mask = (32'd1 << MARVELL_PHY_ADDR);
    uvm_config_db #(mdio_agent_cfg)::set(this, "mdio_slv_agent*", "cfg", mdio_cfg);
    mdio_slv_agent = mdio_agent::type_id::create("mdio_slv_agent", this);

    sgmii_rx_cfg = sgmii_agent_cfg::type_id::create("sgmii_rx_cfg");
    sgmii_rx_cfg.mode        = SGMII_MODE_MASTER;
    sgmii_rx_cfg.has_monitor = 1'b0;
    sgmii_rx_cfg.speed       = SGMII_SPEED_1000M;
    sgmii_rx_cfg.inst_name   = "sgmii_rx_if";
    sgmii_rx_cfg.enable_an   = enable_an;
    sgmii_rx_cfg.update_an_reg_for_speed();
    uvm_config_db #(sgmii_agent_cfg)::set(this, "sgmii_rx_agent*", "cfg", sgmii_rx_cfg);
    sgmii_rx_agent = sgmii_agent::type_id::create("sgmii_rx_agent", this);

    sgmii_tx_cfg = sgmii_agent_cfg::type_id::create("sgmii_tx_cfg");
    sgmii_tx_cfg.mode        = SGMII_MODE_MONITOR;
    sgmii_tx_cfg.has_monitor = 1'b1;
    sgmii_tx_cfg.speed       = SGMII_SPEED_1000M;
    sgmii_tx_cfg.inst_name   = "sgmii_tx_if";
    sgmii_tx_cfg.enable_an   = enable_an;
    sgmii_tx_cfg.update_an_reg_for_speed();
    uvm_config_db #(sgmii_agent_cfg)::set(this, "sgmii_tx_agent*", "cfg", sgmii_tx_cfg);
    sgmii_tx_agent = sgmii_agent::type_id::create("sgmii_tx_agent", this);

    scb = kcu105_scoreboard::type_id::create("scb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    sgmii_tx_agent.ap.connect(scb.act_imp);
  endfunction
endclass

`endif
