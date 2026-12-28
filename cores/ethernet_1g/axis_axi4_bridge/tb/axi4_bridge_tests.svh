`ifndef AXI4_BRIDGE_TESTS_SVH
`define AXI4_BRIDGE_TESTS_SVH

class axi4_bridge_base_test extends uvm_test;
  `uvm_component_utils(axi4_bridge_base_test)

  axi4_bridge_env env;

  function new(string name = "axi4_bridge_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_bridge_env::type_id::create("env", this);
  endfunction

  protected task start_reactive_slave();
    axi4_bridge_slave_reactive_seq slv_seq = axi4_bridge_slave_reactive_seq::type_id::create("slv_seq");
    fork
      slv_seq.start(env.eth_rx_agent.sequencer);
    join_none
  endtask
endclass

class axi4_bridge_master_test extends axi4_bridge_base_test;
  `uvm_component_utils(axi4_bridge_master_test)

  function new(string name = "axi4_bridge_master_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_bridge_master_seq seq = axi4_bridge_master_seq::type_id::create("seq");
    seq.scb = env.scoreboard;
    phase.raise_objection(this);
    start_reactive_slave();
    seq.start(env.eth_tx_agent.sequencer);
    env.scoreboard.wait_for_expected();
    phase.drop_objection(this);
  endtask
endclass

class axi4_bridge_dft_test extends axi4_bridge_base_test;
  `uvm_component_utils(axi4_bridge_dft_test)

  function new(string name = "axi4_bridge_dft_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_bridge_dft_seq seq = axi4_bridge_dft_seq::type_id::create("seq");
    seq.scb = env.scoreboard;
    phase.raise_objection(this);
    start_reactive_slave();
    seq.start(env.eth_tx_agent.sequencer);
    env.scoreboard.wait_for_expected();
    phase.drop_objection(this);
  endtask
endclass

class axi4_bridge_slave_test extends axi4_bridge_base_test;
  `uvm_component_utils(axi4_bridge_slave_test)

  function new(string name = "axi4_bridge_slave_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_bridge_axi_mst_seq seq = axi4_bridge_axi_mst_seq::type_id::create("seq");
    phase.raise_objection(this);
    env.scoreboard.enabled = 1'b0;
    start_reactive_slave();
    seq.start(env.s_axi_mst_agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass

`endif
