`ifndef AXIL_TESTS_SVH
`define AXIL_TESTS_SVH

class axil_base_test extends uvm_test;
  `uvm_component_utils(axil_base_test)

  axil_env       env;
  axil_agent_cfg cfg;

  function new(string name = "axil_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg             = axil_agent_cfg::type_id::create("cfg");
    cfg.mode        = AXIL_MODE_MASTER;
    cfg.has_monitor = 1'b1;
    cfg.inst_name   = "axil_if";
    uvm_config_db#(axil_agent_cfg)::set(this, "env", "cfg", cfg);
    env = axil_env::type_id::create("env", this);
  endfunction
endclass

class axil_single_rw_test extends axil_base_test;
  `uvm_component_utils(axil_single_rw_test)

  function new(string name = "axil_single_rw_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axil_single_rw_seq seq = axil_single_rw_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.agt.sequencer);
    #40ns;
    phase.drop_objection(this);
  endtask
endclass

class axil_wstrb_test extends axil_base_test;
  `uvm_component_utils(axil_wstrb_test)

  function new(string name = "axil_wstrb_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axil_wstrb_seq seq = axil_wstrb_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.start(env.agt.sequencer);
    #40ns;
    phase.drop_objection(this);
  endtask
endclass

class axil_rand_rw_test extends axil_base_test;
  `uvm_component_utils(axil_rand_rw_test)

  function new(string name = "axil_rand_rw_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axil_rand_rw_seq seq = axil_rand_rw_seq::type_id::create("seq");
    phase.raise_objection(this);
    seq.num_txns = 40;
    seq.start(env.agt.sequencer);
    #40ns;
    phase.drop_objection(this);
  endtask
endclass

`endif
