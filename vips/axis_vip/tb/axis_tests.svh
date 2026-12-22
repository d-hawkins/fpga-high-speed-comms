`ifndef AXIS_TESTS_SVH
`define AXIS_TESTS_SVH

class axis_base_test extends uvm_test;
  `uvm_component_utils(axis_base_test)

  axis_env       env;
  axis_agent_cfg mst_cfg;
  axis_agent_cfg slv_cfg;

  function new(string name = "axis_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mst_cfg = axis_agent_cfg::type_id::create("mst_cfg");
    slv_cfg = axis_agent_cfg::type_id::create("slv_cfg");

    mst_cfg.mode            = AXIS_MODE_MASTER;
    mst_cfg.idle_mode       = AXIS_IDLE_RAND; // Randomize bus whenever TVALID == 0

    slv_cfg.mode            = AXIS_MODE_SLAVE;
    slv_cfg.tready_mode     = AXIS_TREADY_RAND_PER_BEAT;
    slv_cfg.tready_high_pct = 50;

    configure_agents();

    uvm_config_db#(axis_agent_cfg)::set(this, "env", "mst_cfg", mst_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "env", "slv_cfg", slv_cfg);

    env = axis_env::type_id::create("env", this);
  endfunction

  virtual function void configure_agents();
    // Override in derived tests to customize idle_mode or tready_mode
  endfunction

  protected task start_reactive_slave();
    axis_slave_reactive_seq slv_seq = axis_slave_reactive_seq::type_id::create("slv_seq");
    fork
      slv_seq.start(env.slave_agent.sequencer);
    join_none
  endtask
endclass

// 1. Deterministic 4-beat packet test with TVALID bubbles and idle bus randomization
class axis_single_pkt_test extends axis_base_test;
  `uvm_component_utils(axis_single_pkt_test)

  function new(string name = "axis_single_pkt_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axis_single_packet_seq mst_seq;
    phase.raise_objection(this);

    start_reactive_slave();

    mst_seq = axis_single_packet_seq::type_id::create("mst_seq");
    mst_seq.num_beats = 4;
    mst_seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_beats(mst_seq.num_beats);
    phase.drop_objection(this);
  endtask
endclass

// 2. Randomized multi-packet test with random TVALID/TREADY stalls and idle bus corruption
class axis_rand_pkt_test extends axis_base_test;
  `uvm_component_utils(axis_rand_pkt_test)

  function new(string name = "axis_rand_pkt_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axis_rand_packet_seq mst_seq;
    phase.raise_objection(this);

    start_reactive_slave();

    mst_seq = axis_rand_packet_seq::type_id::create("mst_seq");
    mst_seq.num_packets = 8;
    mst_seq.start(env.master_agent.sequencer);

    env.scoreboard.wait_for_beats(mst_seq.total_beats_sent);
    phase.drop_objection(this);
  endtask
endclass

// 3. Free-running random TREADY test (TREADY toggles independently of TVALID)
class axis_free_running_rdy_test extends axis_rand_pkt_test;
  `uvm_component_utils(axis_free_running_rdy_test)

  function new(string name = "axis_free_running_rdy_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_agents();
    mst_cfg.idle_mode       = AXIS_IDLE_RAND;
    slv_cfg.tready_mode     = AXIS_TREADY_FREE_RUNNING_RAND;
    slv_cfg.tready_high_pct = 40; // Heavy backpressure (40% duty cycle)
  endfunction
endclass

`endif
