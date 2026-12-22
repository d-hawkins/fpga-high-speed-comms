`ifndef PG047_TESTS_SVH
`define PG047_TESTS_SVH

class pg047_base_test extends uvm_test;
  `uvm_component_utils(pg047_base_test)

  pg047_env        env;
  mdio_agent_cfg   mdio_cfg;
  sgmii_agent_cfg  sgmii_rx_cfg;
  sgmii_agent_cfg  sgmii_tx_cfg;
  gmii_agent_cfg   gmii_tx_cfg;
  gmii_agent_cfg   gmii_rx_cfg;

  sgmii_speed_e    target_speed = SGMII_SPEED_1000M;
  int unsigned     num_frames   = 6;

  function new(string name = "pg047_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    configure_speed();

    mdio_cfg             = mdio_agent_cfg::type_id::create("mdio_cfg");
    mdio_cfg.mode        = MDIO_MODE_MASTER;
    mdio_cfg.has_monitor = 1'b0;
    mdio_cfg.inst_name   = "mdio_if";

    // SGMII RX drives PG047 rxp/rxn (advertises target_speed in /C1/C2/ AN config_reg)
    sgmii_rx_cfg             = sgmii_agent_cfg::type_id::create("sgmii_rx_cfg");
    sgmii_rx_cfg.mode        = SGMII_MODE_MASTER;
    sgmii_rx_cfg.has_monitor = 1'b0;
    sgmii_rx_cfg.speed       = target_speed;
    sgmii_rx_cfg.enable_an   = 1'b1;
    sgmii_rx_cfg.inst_name   = "sgmii_rx_if";
    sgmii_rx_cfg.update_an_reg_for_speed();

    // SGMII TX monitors PG047 txp/txn
    sgmii_tx_cfg             = sgmii_agent_cfg::type_id::create("sgmii_tx_cfg");
    sgmii_tx_cfg.mode        = SGMII_MODE_MONITOR;
    sgmii_tx_cfg.has_monitor = 1'b1;
    sgmii_tx_cfg.speed       = target_speed;
    sgmii_tx_cfg.enable_an   = 1'b1;
    sgmii_tx_cfg.inst_name   = "sgmii_tx_if";

    // GMII TX drives PG047 gmii_txd/en/er (8-bit octet mode paced by PG047 sgmii_clk_en)
    gmii_tx_cfg             = gmii_agent_cfg::type_id::create("gmii_tx_cfg");
    gmii_tx_cfg.mode        = GMII_MODE_MASTER;
    gmii_tx_cfg.has_monitor = 1'b0;
    gmii_tx_cfg.speed       = GMII_SPEED_1000M;
    gmii_tx_cfg.inst_name   = "gmii_tx_if";

    // GMII RX monitors PG047 gmii_rxd/dv/er (8-bit octet mode paced by PG047 sgmii_clk_en)
    gmii_rx_cfg             = gmii_agent_cfg::type_id::create("gmii_rx_cfg");
    gmii_rx_cfg.mode        = GMII_MODE_MONITOR;
    gmii_rx_cfg.has_monitor = 1'b1;
    gmii_rx_cfg.speed       = GMII_SPEED_1000M;
    gmii_rx_cfg.inst_name   = "gmii_rx_if";

    uvm_config_db#(mdio_agent_cfg)::set(this,  "env", "mdio_cfg",     mdio_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "sgmii_rx_cfg", sgmii_rx_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "sgmii_tx_cfg", sgmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "env", "gmii_tx_cfg",  gmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "env", "gmii_rx_cfg",  gmii_rx_cfg);

    env = pg047_env::type_id::create("env", this);
  endfunction

  virtual function void configure_speed();
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_mdio_linkup_seq   an_seq;
    pg047_sgmii_traffic_seq s2g_seq;
    pg047_gmii_traffic_seq  g2s_seq;

    phase.raise_objection(this);

    // 1. Configure PG047 via MDIO, trigger sgmii_rx_if AN exchange right after BMCR write,
    //    and poll BMSR until Auto-Negotiation and Link Status complete.
    an_seq = pg047_mdio_linkup_seq::type_id::create("an_seq");
    an_seq.phy_addr     = 5'd1;
    an_seq.sgmii_rx_acc = sgmii_rx_cfg.acc;
    an_seq.start(env.mdio_agt.sequencer);

    // 2. Launch simultaneous bidirectional traffic (SGMII -> GMII and GMII -> SGMII)
    s2g_seq = pg047_sgmii_traffic_seq::type_id::create("s2g_seq");
    g2s_seq = pg047_gmii_traffic_seq::type_id::create("g2s_seq");
    s2g_seq.num_frames = num_frames;
    g2s_seq.num_frames = num_frames;

    fork
      s2g_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_seq.start(env.gmii_tx_agt.sequencer);
    join

    // 3. Wait until dual scoreboards verify all frames in both directions
    env.scoreboard.wait_for_all_frames(num_frames, num_frames);
    phase.drop_objection(this);
  endtask
endclass

// Test 1: 1000 Mbps Full-Duplex with SGMII Auto-Negotiation
class pg047_1000m_test extends pg047_base_test;
  `uvm_component_utils(pg047_1000m_test)

  function new(string name = "pg047_1000m_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_1000M;
    num_frames   = 6;
  endfunction
endclass

// Test 2: 100 Mbps Full-Duplex with SGMII Auto-Negotiation (10x symbol replication + sgmii_clk_en)
class pg047_100m_test extends pg047_base_test;
  `uvm_component_utils(pg047_100m_test)

  function new(string name = "pg047_100m_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_100M;
    num_frames   = 4;
  endfunction
endclass

// Test 3: 10 Mbps Full-Duplex with SGMII Auto-Negotiation (100x symbol replication + sgmii_clk_en)
class pg047_10m_test extends pg047_base_test;
  `uvm_component_utils(pg047_10m_test)

  function new(string name = "pg047_10m_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_10M;
    num_frames   = 2;
  endfunction
endclass

// Test 4: Bidirectional CRC Error & Error-Symbol (/V/ K30.7 & gmii_tx_er) Propagation & Recovery
class pg047_err_inject_test extends pg047_base_test;
  `uvm_component_utils(pg047_err_inject_test)

  function new(string name = "pg047_err_inject_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_1000M;
    num_frames   = 6;
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_mdio_linkup_seq an_seq;
    pg047_sgmii_err_seq   s2g_err_seq;
    pg047_gmii_err_seq    g2s_err_seq;

    phase.raise_objection(this);

    an_seq = pg047_mdio_linkup_seq::type_id::create("an_seq");
    an_seq.phy_addr     = 5'd1;
    an_seq.sgmii_rx_acc = sgmii_rx_cfg.acc;
    an_seq.start(env.mdio_agt.sequencer);

    s2g_err_seq = pg047_sgmii_err_seq::type_id::create("s2g_err_seq");
    g2s_err_seq = pg047_gmii_err_seq::type_id::create("g2s_err_seq");

    fork
      s2g_err_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_err_seq.start(env.gmii_tx_agt.sequencer);
    join

    env.scoreboard.wait_for_all_frames(6, 6);
    phase.drop_objection(this);
  endtask
endclass

// Test 5: Min/Max Ethernet Frame Size (64B..1518B) & Minimum 12-Cycle IPG Stress Test
class pg047_frame_stress_test extends pg047_base_test;
  `uvm_component_utils(pg047_frame_stress_test)

  function new(string name = "pg047_frame_stress_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_1000M;
    num_frames   = 6;
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_mdio_linkup_seq  an_seq;
    pg047_sgmii_stress_seq s2g_stress_seq;
    pg047_gmii_stress_seq  g2s_stress_seq;

    phase.raise_objection(this);

    an_seq = pg047_mdio_linkup_seq::type_id::create("an_seq");
    an_seq.phy_addr     = 5'd1;
    an_seq.sgmii_rx_acc = sgmii_rx_cfg.acc;
    an_seq.start(env.mdio_agt.sequencer);

    s2g_stress_seq = pg047_sgmii_stress_seq::type_id::create("s2g_stress_seq");
    g2s_stress_seq = pg047_gmii_stress_seq::type_id::create("g2s_stress_seq");

    fork
      s2g_stress_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_stress_seq.start(env.gmii_tx_agt.sequencer);
    join

    env.scoreboard.wait_for_all_frames(6, 6);
    phase.drop_objection(this);
  endtask
endclass

// Test 6: Dynamic Live Speed Renegotiation (1000 Mbps -> Traffic -> 100 Mbps AN -> Traffic)
class pg047_reconfig_speed_test extends pg047_base_test;
  `uvm_component_utils(pg047_reconfig_speed_test)

  function new(string name = "pg047_reconfig_speed_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_speed();
    target_speed = SGMII_SPEED_1000M;
    num_frames   = 3;
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_mdio_linkup_seq   an_seq;
    pg047_sgmii_traffic_seq s2g_seq;
    pg047_gmii_traffic_seq  g2s_seq;

    phase.raise_objection(this);

    // Phase 1: Negotiate 1000 Mbps Full-Duplex and transfer 3 bidirectional frames
    an_seq = pg047_mdio_linkup_seq::type_id::create("an_seq_1g");
    an_seq.phy_addr     = 5'd1;
    an_seq.sgmii_rx_acc = sgmii_rx_cfg.acc;
    an_seq.start(env.mdio_agt.sequencer);

    s2g_seq = pg047_sgmii_traffic_seq::type_id::create("s2g_seq_1g");
    g2s_seq = pg047_gmii_traffic_seq::type_id::create("g2s_seq_1g");
    s2g_seq.num_frames = 3;
    g2s_seq.num_frames = 3;

    fork
      s2g_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_seq.start(env.gmii_tx_agt.sequencer);
    join
    env.scoreboard.wait_for_all_frames(3, 3);

    // Phase 2: Dynamically switch link partner to 100 Mbps and renegotiate over MDIO
    `uvm_info("RECONFIG_SPD", "Reconfiguring SGMII link from 1000 Mbps -> 100 Mbps via live SGMII AN...", UVM_LOW)
    sgmii_rx_cfg.speed = SGMII_SPEED_100M;
    sgmii_rx_cfg.update_an_reg_for_speed();
    sgmii_tx_cfg.speed = SGMII_SPEED_100M;
    sgmii_tx_cfg.update_an_reg_for_speed();

    sgmii_rx_cfg.acc.configure_link(SGMII_SPEED_100M, 1'b1, sgmii_rx_cfg.an_cfg_reg, 1'b1);
    sgmii_tx_cfg.acc.configure_link(SGMII_SPEED_100M, 1'b1, sgmii_tx_cfg.an_cfg_reg, 1'b0);

    an_seq = pg047_mdio_linkup_seq::type_id::create("an_seq_100m");
    an_seq.phy_addr     = 5'd1;
    an_seq.sgmii_rx_acc = sgmii_rx_cfg.acc;
    an_seq.start(env.mdio_agt.sequencer);

    if (an_seq.lpa_val[11:10] != 2'b01) begin
      `uvm_error("RECONFIG_SPD", $sformatf("Expected 100M LPA speed (2'b01), got LPA=0x%04h", an_seq.lpa_val))
    end

    // Phase 3: Transfer 3 more bidirectional frames at 100 Mbps (total 6 in each direction)
    s2g_seq = pg047_sgmii_traffic_seq::type_id::create("s2g_seq_100m");
    g2s_seq = pg047_gmii_traffic_seq::type_id::create("g2s_seq_100m");
    s2g_seq.num_frames = 3;
    g2s_seq.num_frames = 3;

    fork
      s2g_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_seq.start(env.gmii_tx_agt.sequencer);
    join

    env.scoreboard.wait_for_all_frames(6, 6);
    phase.drop_objection(this);
  endtask
endclass
`endif
