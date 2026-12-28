`ifndef AXI4_TESTS_SVH
`define AXI4_TESTS_SVH

class axi4_base_test extends uvm_test;
  `uvm_component_utils(axi4_base_test)

  axi4_env env;

  function new(string name = "axi4_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_env::type_id::create("env", this);
  endfunction
endclass

class axi4_single_rw_test extends axi4_base_test;
  `uvm_component_utils(axi4_single_rw_test)

  function new(string name = "axi4_single_rw_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_single_rw_seq seq = axi4_single_rw_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.mst_agent.sequencer);
    #50ns;
    phase.drop_objection(this);
  endtask
endclass

class axi4_burst_sweep_test extends axi4_base_test;
  `uvm_component_utils(axi4_burst_sweep_test)

  function new(string name = "axi4_burst_sweep_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_burst_sweep_seq seq = axi4_burst_sweep_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.mst_agent.sequencer);
    #50ns;
    phase.drop_objection(this);
  endtask
endclass

class axi4_rand_burst_test extends axi4_base_test;
  `uvm_component_utils(axi4_rand_burst_test)

  function new(string name = "axi4_rand_burst_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_rand_burst_seq seq = axi4_rand_burst_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.mst_agent.sequencer);
    #50ns;
    phase.drop_objection(this);
  endtask
endclass

`endif

