`ifndef SGMII_TESTS_SVH
`define SGMII_TESTS_SVH

class sgmii_base_test extends uvm_test;
  `uvm_component_utils(sgmii_base_test)

  sgmii_env       env;
  sgmii_agent_cfg mst_cfg;
  sgmii_agent_cfg mon_cfg;

  function new(string name = "sgmii_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mst_cfg = sgmii_agent_cfg::type_id::create("mst_cfg");
    mon_cfg = sgmii_agent_cfg::type_id::create("mon_cfg");

    mst_cfg.mode        = SGMII_MODE_MASTER;
    mst_cfg.has_monitor = 1'b0;
    mst_cfg.speed       = SGMII_SPEED_1000M;
    mst_cfg.enable_an   = 1'b1;
    mst_cfg.inst_name   = "sgmii_loopback_if";

    mon_cfg.mode        = SGMII_MODE_MONITOR;
    mon_cfg.has_monitor = 1'b1;
    mon_cfg.speed       = SGMII_SPEED_1000M;
    mon_cfg.enable_an   = 1'b1;
    mon_cfg.inst_name   = "sgmii_loopback_if";

    configure_agents();

    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "mst_cfg", mst_cfg);
    uvm_config_db#(sgmii_agent_cfg)::set(this, "env", "mon_cfg", mon_cfg);

    env = sgmii_env::type_id::create("env", this);
  endfunction

  virtual function void configure_agents();
  endfunction
endclass

// 1. Deterministic single frame @ 1000M with SGMII Auto-Negotiation enabled
class sgmii_single_frame_test extends sgmii_base_test;
  `uvm_component_utils(sgmii_single_frame_test)

  function new(string name = "sgmii_single_frame_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    sgmii_single_frame_seq seq;
    phase.raise_objection(this);

    seq = sgmii_single_frame_seq::type_id::create("seq");
    seq.payload_len = 64;
    seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_frames(1);
    phase.drop_objection(this);
  endtask
endclass

// 2. Deterministic single frame @ 1000M with Auto-Negotiation disabled (enable_an = 0)
class sgmii_no_an_test extends sgmii_single_frame_test;
  `uvm_component_utils(sgmii_no_an_test)

  function new(string name = "sgmii_no_an_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_agents();
    mst_cfg.enable_an = 1'b0;
    mon_cfg.enable_an = 1'b0;
  endfunction
endclass

// 3. Randomized 8-frame test @ 1000M
class sgmii_rand_frame_test extends sgmii_base_test;
  `uvm_component_utils(sgmii_rand_frame_test)

  int unsigned num_frames = 8;

  function new(string name = "sgmii_rand_frame_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    sgmii_rand_frame_seq seq;
    phase.raise_objection(this);

    seq = sgmii_rand_frame_seq::type_id::create("seq");
    seq.num_frames = num_frames;
    seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_frames(seq.num_frames);
    phase.drop_objection(this);
  endtask
endclass

// 4. 100 Mbps SGMII (10x octet replication) randomized test
class sgmii_100m_rand_test extends sgmii_rand_frame_test;
  `uvm_component_utils(sgmii_100m_rand_test)

  function new(string name = "sgmii_100m_rand_test", uvm_component parent = null);
    super.new(name, parent);
    num_frames = 4;
  endfunction

  virtual function void configure_agents();
    mst_cfg.speed = SGMII_SPEED_100M;
    mon_cfg.speed = SGMII_SPEED_100M;
  endfunction
endclass

`endif
