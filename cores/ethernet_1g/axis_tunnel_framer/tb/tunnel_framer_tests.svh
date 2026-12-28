`ifndef TUNNEL_FRAMER_TESTS_SVH
`define TUNNEL_FRAMER_TESTS_SVH

class tunnel_framer_base_test extends uvm_test;
  `uvm_component_utils(tunnel_framer_base_test)

  tunnel_framer_env env;

  function new(string name = "tunnel_framer_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = tunnel_framer_env::type_id::create("env", this);
  endfunction

  protected task start_reactive_slave();
    tunnel_framer_slave_reactive_seq slv_seq = tunnel_framer_slave_reactive_seq::type_id::create("slv_seq");
    fork
      slv_seq.start(env.eth_rx_agent.sequencer);
    join_none
  endtask
endclass

class tunnel_framer_status_test extends tunnel_framer_base_test;
  `uvm_component_utils(tunnel_framer_status_test)

  function new(string name = "tunnel_framer_status_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    tunnel_framer_status_seq seq = tunnel_framer_status_seq::type_id::create("seq");
    seq.scb = env.scoreboard;
    phase.raise_objection(this);
    start_reactive_slave();
    seq.start(env.eth_tx_agent.sequencer);
    env.scoreboard.wait_for_expected();
    phase.drop_objection(this);
  endtask
endclass

class tunnel_framer_master_test extends tunnel_framer_base_test;
  `uvm_component_utils(tunnel_framer_master_test)

  function new(string name = "tunnel_framer_master_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    tunnel_framer_master_seq seq = tunnel_framer_master_seq::type_id::create("seq");
    seq.scb = env.scoreboard;
    phase.raise_objection(this);
    start_reactive_slave();
    seq.start(env.eth_tx_agent.sequencer);
    env.scoreboard.wait_for_expected();
    phase.drop_objection(this);
  endtask
endclass

class tunnel_framer_slave_test extends tunnel_framer_base_test;
  `uvm_component_utils(tunnel_framer_slave_test)

  function new(string name = "tunnel_framer_slave_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    tunnel_framer_slave_seq seq = tunnel_framer_slave_seq::type_id::create("seq");
    seq.scb = env.scoreboard;
    phase.raise_objection(this);
    start_reactive_slave();
    seq.start(env.eth_tx_agent.sequencer);
    env.scoreboard.wait_for_expected();
    // Wait for persistent trigger
    uvm_event_pool::get_global("slave_rx_done").wait_ptrigger();
    phase.drop_objection(this);
  endtask
endclass

`endif
