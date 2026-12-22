`ifndef MDIO_TESTS_SVH
`define MDIO_TESTS_SVH

class mdio_base_test extends uvm_test;
  `uvm_component_utils(mdio_base_test)

  mdio_env env;

  function new(string name = "mdio_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = mdio_env::type_id::create("env", this);
  endfunction

  protected task start_slave_responder();
    mdio_slave_reactive_seq slv_seq = mdio_slave_reactive_seq::type_id::create("slv_seq");
    fork
      slv_seq.start(env.slave_agent.sequencer);
    join_none
  endtask
endclass

// -----------------------------------------------------------------------------
// Debug Test 1: Single Deterministic Clause 22 Write + Read
// -----------------------------------------------------------------------------
class mdio_c22_single_test extends mdio_base_test;
  `uvm_component_utils(mdio_c22_single_test)

  function new(string name = "mdio_c22_single_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    mdio_c22_single_wr_rd_seq mst_seq;
    phase.raise_objection(this);

    start_slave_responder();

    mst_seq = mdio_c22_single_wr_rd_seq::type_id::create("mst_seq");
    mst_seq.start(env.master_agent.sequencer);

    // Wait until scoreboard completes the 1 expected read check (no # delays)
    env.scoreboard.wait_for_reads(1);
    phase.drop_objection(this);
  endtask
endclass

// -----------------------------------------------------------------------------
// Debug Test 2: Single Deterministic Clause 45 Write + Read
// -----------------------------------------------------------------------------
class mdio_c45_single_test extends mdio_base_test;
  `uvm_component_utils(mdio_c45_single_test)

  function new(string name = "mdio_c45_single_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    mdio_c45_single_wr_rd_seq mst_seq;
    phase.raise_objection(this);

    start_slave_responder();

    mst_seq = mdio_c45_single_wr_rd_seq::type_id::create("mst_seq");
    mst_seq.start(env.master_agent.sequencer);

    // Wait until scoreboard completes the 1 expected read check (no # delays)
    env.scoreboard.wait_for_reads(1);
    phase.drop_objection(this);
  endtask
endclass

// -----------------------------------------------------------------------------
// Random Test 3: Clause 22 Random Multi-Register Write + Readback
// -----------------------------------------------------------------------------
class mdio_c22_rand_test extends mdio_base_test;
  `uvm_component_utils(mdio_c22_rand_test)

  function new(string name = "mdio_c22_rand_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    mdio_c22_rand_wr_rd_seq mst_seq;
    phase.raise_objection(this);

    start_slave_responder();

    mst_seq = mdio_c22_rand_wr_rd_seq::type_id::create("mst_seq");
    mst_seq.num_regs = 10;
    mst_seq.start(env.master_agent.sequencer);

    // Wait until scoreboard verifies all 10 readbacks (no # delays)
    env.scoreboard.wait_for_reads(mst_seq.num_regs);
    phase.drop_objection(this);
  endtask
endclass

// -----------------------------------------------------------------------------
// Random Test 4: Clause 45 Random Multi-Register Write + Readback
// -----------------------------------------------------------------------------
class mdio_c45_rand_test extends mdio_base_test;
  `uvm_component_utils(mdio_c45_rand_test)

  function new(string name = "mdio_c45_rand_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    mdio_c45_rand_wr_rd_seq mst_seq;
    phase.raise_objection(this);

    start_slave_responder();

    mst_seq = mdio_c45_rand_wr_rd_seq::type_id::create("mst_seq");
    mst_seq.num_regs = 10;
    mst_seq.start(env.master_agent.sequencer);

    // Wait until scoreboard verifies all 10 readbacks (no # delays)
    env.scoreboard.wait_for_reads(mst_seq.num_regs);
    phase.drop_objection(this);
  endtask
endclass

`endif
