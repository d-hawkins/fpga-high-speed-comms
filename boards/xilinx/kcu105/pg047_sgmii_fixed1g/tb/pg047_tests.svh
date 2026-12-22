`ifndef PG047_TESTS_SVH
`define PG047_TESTS_SVH

class pg047_base_test extends uvm_test;
  `uvm_component_utils(pg047_base_test)

  pg047_env        env;
  sgmii_agent_cfg  sgmii_rx_cfg;
  sgmii_agent_cfg  sgmii_tx_cfg;
  gmii_agent_cfg   gmii_tx_cfg;
  gmii_agent_cfg   gmii_rx_cfg;

  int unsigned     num_frames = 8;

  function new(string name = "pg047_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // SGMII RX drives PG047 rxp/rxn in Fixed 1000M mode (enable_an = 0 -> /I1/I2/ idles)
    sgmii_rx_cfg             = sgmii_agent_cfg::type_id::create("sgmii_rx_cfg");
    sgmii_rx_cfg.mode        = SGMII_MODE_MASTER;
    sgmii_rx_cfg.has_monitor = 1'b0;
    sgmii_rx_cfg.speed       = SGMII_SPEED_1000M;
    sgmii_rx_cfg.enable_an   = 1'b0;
    sgmii_rx_cfg.inst_name   = "sgmii_rx_if";

    // SGMII TX monitors PG047 txp/txn in Fixed 1000M mode
    sgmii_tx_cfg             = sgmii_agent_cfg::type_id::create("sgmii_tx_cfg");
    sgmii_tx_cfg.mode        = SGMII_MODE_MONITOR;
    sgmii_tx_cfg.has_monitor = 1'b1;
    sgmii_tx_cfg.speed       = SGMII_SPEED_1000M;
    sgmii_tx_cfg.enable_an   = 1'b0;
    sgmii_tx_cfg.inst_name   = "sgmii_tx_if";

    // GMII TX drives PG047 gmii_txd/en/er at 125 MHz
    gmii_tx_cfg             = gmii_agent_cfg::type_id::create("gmii_tx_cfg");
    gmii_tx_cfg.mode        = GMII_MODE_MASTER;
    gmii_tx_cfg.has_monitor = 1'b0;
    gmii_tx_cfg.speed       = GMII_SPEED_1000M;
    gmii_tx_cfg.inst_name   = "gmii_tx_if";

    // GMII RX monitors PG047 gmii_rxd/dv/er at 125 MHz
    gmii_rx_cfg             = gmii_agent_cfg::type_id::create("gmii_rx_cfg");
    gmii_rx_cfg.mode        = GMII_MODE_MONITOR;
    gmii_rx_cfg.has_monitor = 1'b1;
    gmii_rx_cfg.speed       = GMII_SPEED_1000M;
    gmii_rx_cfg.inst_name   = "gmii_rx_if";

    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "sgmii_rx_cfg", sgmii_rx_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "sgmii_tx_cfg", sgmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "env", "gmii_tx_cfg",  gmii_tx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this,  "env", "gmii_rx_cfg",  gmii_rx_cfg);

    env = pg047_env::type_id::create("env", this);
  endfunction

  // Wait for SGMII RX link sync (/K28.5/ comma lock + initial /I1/I2/ idle stabilization)
  virtual task wait_fixed1g_link_ready();
    sgmii_rx_cfg.acc.wait_link_up();
    #2us;
    `uvm_info("FIXED1G_LINK", "Fixed 1000 Mbps SGMII link synchronized and ready for traffic.", UVM_LOW)
  endtask

  virtual task run_phase(uvm_phase phase);
    pg047_sgmii_traffic_seq s2g_seq;
    pg047_gmii_traffic_seq  g2s_seq;

    phase.raise_objection(this);

    wait_fixed1g_link_ready();

    s2g_seq = pg047_sgmii_traffic_seq::type_id::create("s2g_seq");
    g2s_seq = pg047_gmii_traffic_seq::type_id::create("g2s_seq");
    s2g_seq.num_frames = num_frames;
    g2s_seq.num_frames = num_frames;

    fork
      s2g_seq.start(env.sgmii_rx_agt.sequencer);
      g2s_seq.start(env.gmii_tx_agt.sequencer);
    join

    env.scoreboard.wait_for_all_frames(num_frames, num_frames);
    phase.drop_objection(this);
  endtask
endclass

// Test 1: Fixed 1000 Mbps Full-Duplex Bidirectional Randomized Traffic
class pg047_1000m_test extends pg047_base_test;
  `uvm_component_utils(pg047_1000m_test)

  function new(string name = "pg047_1000m_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

// Test 2: Bidirectional CRC Error & Error-Symbol (/V/ K30.7 & gmii_tx_er) Propagation & Recovery
class pg047_err_inject_test extends pg047_base_test;
  `uvm_component_utils(pg047_err_inject_test)

  function new(string name = "pg047_err_inject_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_sgmii_err_seq s2g_err_seq;
    pg047_gmii_err_seq  g2s_err_seq;

    phase.raise_objection(this);

    wait_fixed1g_link_ready();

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

// Test 3: Min/Max Ethernet Frame Size (64B..1518B) & Minimum 12-Cycle IPG Stress Test
class pg047_frame_stress_test extends pg047_base_test;
  `uvm_component_utils(pg047_frame_stress_test)

  function new(string name = "pg047_frame_stress_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    pg047_sgmii_stress_seq s2g_stress_seq;
    pg047_gmii_stress_seq  g2s_stress_seq;

    phase.raise_objection(this);

    wait_fixed1g_link_ready();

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

`endif
