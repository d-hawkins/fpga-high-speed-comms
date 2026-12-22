`ifndef GMII_TESTS_SVH
`define GMII_TESTS_SVH

class gmii_base_test extends uvm_test;
  `uvm_component_utils(gmii_base_test)

  gmii_env       env;
  gmii_agent_cfg mst_cfg;
  gmii_agent_cfg mon_cfg;

  function new(string name = "gmii_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mst_cfg = gmii_agent_cfg::type_id::create("mst_cfg");
    mon_cfg = gmii_agent_cfg::type_id::create("mon_cfg");

    mst_cfg.mode      = GMII_MODE_MASTER;
    mst_cfg.speed     = GMII_SPEED_1000M;
    mst_cfg.inst_name = "gmii_loopback_if";

    mon_cfg.mode      = GMII_MODE_MONITOR;
    mon_cfg.speed     = GMII_SPEED_1000M;
    mon_cfg.inst_name = "gmii_loopback_if";

    configure_agents();

    uvm_config_db#(gmii_agent_cfg)::set(this, "env", "mst_cfg", mst_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "env", "mon_cfg", mon_cfg);

    env = gmii_env::type_id::create("env", this);
  endfunction

  virtual function void configure_agents();
  endfunction
endclass

// 1. Deterministic single 1000M GMII frame test
class gmii_single_frame_test extends gmii_base_test;
  `uvm_component_utils(gmii_single_frame_test)

  function new(string name = "gmii_single_frame_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    gmii_single_frame_seq seq;
    phase.raise_objection(this);

    seq = gmii_single_frame_seq::type_id::create("seq");
    seq.payload_len = 64;
    seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_frames(1);
    phase.drop_objection(this);
  endtask
endclass

// 2. Randomized 10-frame 1000M GMII test
class gmii_rand_frame_test extends gmii_base_test;
  `uvm_component_utils(gmii_rand_frame_test)

  function new(string name = "gmii_rand_frame_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    gmii_rand_frame_seq seq;
    phase.raise_objection(this);

    seq = gmii_rand_frame_seq::type_id::create("seq");
    seq.num_frames = 10;
    seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_frames(seq.num_frames);
    phase.drop_objection(this);
  endtask
endclass

// 3. 100 Mbps MII nibble-mode randomized test
class gmii_100m_rand_test extends gmii_rand_frame_test;
  `uvm_component_utils(gmii_100m_rand_test)

  function new(string name = "gmii_100m_rand_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_agents();
    mst_cfg.speed = GMII_SPEED_100M;
    mon_cfg.speed = GMII_SPEED_100M;
  endfunction
endclass

`endif
