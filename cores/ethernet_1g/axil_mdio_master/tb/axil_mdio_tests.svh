// ----------------------------------------------------------------------------
// axil_mdio_tests.svh
//
// UVM Test library for axil_mdio_master.
// ----------------------------------------------------------------------------

`ifndef AXIL_MDIO_TESTS_SVH
`define AXIL_MDIO_TESTS_SVH

// ----------------------------------------------------------------------------
// Base Test
// ----------------------------------------------------------------------------
class axil_mdio_base_test extends uvm_test;
  `uvm_component_utils(axil_mdio_base_test)

  axil_mdio_env            env;
  mdio_slave_responder_seq slv_seq;

  function new(string name = "axil_mdio_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axil_mdio_env::type_id::create("env", this);
  endfunction

  virtual task start_mdio_slave();
    fork
      begin
        slv_seq  = mdio_slave_responder_seq::type_id::create("slv_seq");
        slv_seq.start(env.mdio_agt.sequencer);
      end
    join_none
  endtask

  virtual task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    env.sb_acc.wait_reset_done();
    start_mdio_slave();
    run_test_body();
    env.sb_acc.wait_cycles(20);
    phase.drop_objection(this);
  endtask

  virtual task run_test_body();
    // Override in derived tests
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 1: Register Smoke & Byte Strobe Test
// ----------------------------------------------------------------------------
class axil_mdio_reg_smoke_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_reg_smoke_test)

  function new(string name = "axil_mdio_reg_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_reg_smoke_seq seq = axil_mdio_reg_smoke_seq::type_id::create("seq");
    seq.start(env.axil_agt.sequencer);
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 2: Clause 22 Read/Write & Preamble Suppression Test
// ----------------------------------------------------------------------------
class axil_mdio_c22_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_c22_test)

  function new(string name = "axil_mdio_c22_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_c22_rw_seq seq = axil_mdio_c22_rw_seq::type_id::create("seq");
    seq.start(env.axil_agt.sequencer);
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 3: Clause 45 Address, Write, Read & Post-Read-Increment Test
// ----------------------------------------------------------------------------
class axil_mdio_c45_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_c45_test)

  function new(string name = "axil_mdio_c45_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_c45_rw_seq seq = axil_mdio_c45_rw_seq::type_id::create("seq");
    seq.start(env.axil_agt.sequencer);
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 4: PHY Reset & Interrupt Control Test
// ----------------------------------------------------------------------------
class axil_mdio_phy_irq_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_phy_irq_test)

  function new(string name = "axil_mdio_phy_irq_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_phy_ctrl_irq_seq seq = axil_mdio_phy_ctrl_irq_seq::type_id::create("seq");
    seq.sb_acc = env.sb_acc;
    seq.start(env.axil_agt.sequencer);
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 5: No-ACK Detection Test
// ----------------------------------------------------------------------------
class axil_mdio_no_ack_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_no_ack_test)

  function new(string name = "axil_mdio_no_ack_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_no_ack_seq seq = axil_mdio_no_ack_seq::type_id::create("seq");
    // Verify No-ACK on unpopulated PHY 0x1F while slave remains active for other PHYs
    env.mdio_cfg.acc.set_phy_addr_mask(32'h7FFF_FFFF); // Disable PHY 0x1F live
    env.sb.expect_no_ack = 1'b1;
    seq.start(env.axil_agt.sequencer);
    env.sb.expect_no_ack = 1'b0;
    env.mdio_cfg.acc.set_phy_addr_mask(32'hFFFF_FFFF); // Re-enable all PHYs
  endtask
endclass

// ----------------------------------------------------------------------------
// Test 6: Full Regression Test (Runs All Scenarios Sequentially)
// ----------------------------------------------------------------------------
class axil_mdio_full_reg_test extends axil_mdio_base_test;
  `uvm_component_utils(axil_mdio_full_reg_test)

  function new(string name = "axil_mdio_full_reg_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_test_body();
    axil_mdio_reg_smoke_seq    smoke_seq = axil_mdio_reg_smoke_seq::type_id::create("smoke_seq");
    axil_mdio_c22_rw_seq       c22_seq   = axil_mdio_c22_rw_seq::type_id::create("c22_seq");
    axil_mdio_c45_rw_seq       c45_seq   = axil_mdio_c45_rw_seq::type_id::create("c45_seq");
    axil_mdio_phy_ctrl_irq_seq irq_seq   = axil_mdio_phy_ctrl_irq_seq::type_id::create("irq_seq");
    axil_mdio_no_ack_seq       nack_seq  = axil_mdio_no_ack_seq::type_id::create("nack_seq");

    smoke_seq.start(env.axil_agt.sequencer);
    c22_seq.start(env.axil_agt.sequencer);
    c45_seq.start(env.axil_agt.sequencer);

    irq_seq.sb_acc = env.sb_acc;
    irq_seq.start(env.axil_agt.sequencer);

    // Verify No-ACK on unpopulated PHY 0x1F while slave remains active for other PHYs
    env.mdio_cfg.acc.set_phy_addr_mask(32'h7FFF_FFFF); // Disable PHY 0x1F live
    env.sb.expect_no_ack = 1'b1;
    nack_seq.start(env.axil_agt.sequencer);
    env.sb.expect_no_ack = 1'b0;
    env.mdio_cfg.acc.set_phy_addr_mask(32'hFFFF_FFFF); // Re-enable all PHYs
  endtask
endclass

`endif
