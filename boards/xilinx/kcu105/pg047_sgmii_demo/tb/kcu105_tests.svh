`ifndef KCU105_TESTS_SVH
`define KCU105_TESTS_SVH

class kcu105_base_test extends uvm_test;
  `uvm_component_utils(kcu105_base_test)

  kcu105_env env;

  function new(string name = "kcu105_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = kcu105_env::type_id::create("env", this);
  endfunction

  task start_mdio_slave();
    kcu105_mdio_slave_seq slv_seq = kcu105_mdio_slave_seq::type_id::create("slv_seq");
    fork
      slv_seq.start(env.mdio_slv_agent.sequencer);
    join_none
  endtask

  // Trigger SGMII link bring-up, wait for SGMII BFM AN exchange (~282 us) to complete,
  // and poll GPIO2_DATA (status[15:0] = eth_status_vector) until status_vector[0] (link up) is asserted
  task wait_for_sgmii_link(kcu105_axil_base_seq seq);
    bit [31:0] st;
    int unsigned polls = 0;

    if (env.enable_an) begin
      env.sgmii_rx_cfg.acc.restart_an();
    end
    env.sgmii_rx_cfg.acc.wait_link_up();

    do begin
      seq.axil_read(GPIO_BASE_ADDR + 32'h08, st);
      polls++;
      if (polls > 500) begin
        `uvm_fatal("LINK_TIMEOUT", $sformatf("Timed out waiting for SGMII link up (status=0x%08h)", st))
      end
    end while (st[0] !== 1'b1);
    `uvm_info("LINK_UP", $sformatf("SGMII link synchronized after %0d polls (status_vector=0x%04h)", polls, st[15:0]), UVM_LOW)
  endtask

  task verify_bridge_counters(kcu105_axil_base_seq seq, int unsigned expected_frames);
    bit [31:0] tx_cnt, rx_cnt;
    seq.axil_read(BRIDGE_BASE_ADDR + 32'h20, tx_cnt);
    seq.axil_read(BRIDGE_BASE_ADDR + 32'h24, rx_cnt);
    `uvm_info("BRIDGE_CNT", $sformatf("Hardware Bridge Counters: TX=%0d, RX=%0d (expected=%0d)",
      tx_cnt, rx_cnt, expected_frames), UVM_LOW)
    if (tx_cnt !== expected_frames || rx_cnt !== expected_frames) begin
      `uvm_error("BRIDGE_CNT", $sformatf("Counter mismatch: expected %0d, got TX=%0d RX=%0d",
        expected_frames, tx_cnt, rx_cnt))
    end
  endtask
endclass

class kcu105_smoke_test extends kcu105_base_test;
  `uvm_component_utils(kcu105_smoke_test)

  function new(string name = "kcu105_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    kcu105_bringup_seq       bringup_seq;
    kcu105_sgmii_traffic_seq traffic_seq;

    phase.raise_objection(this);
    start_mdio_slave();

    bringup_seq = kcu105_bringup_seq::type_id::create("bringup_seq");
    bringup_seq.enable_an = env.enable_an;
    bringup_seq.start(env.axi_agent.sqr);

    wait_for_sgmii_link(bringup_seq);

    traffic_seq = kcu105_sgmii_traffic_seq::type_id::create("traffic_seq");
    traffic_seq.num_frames = 4;
    traffic_seq.start(env.sgmii_rx_agent.sequencer);

    // Wait for all 4 frames to loop back through TX before checking counters
    begin
      int unsigned polls = 0;
      do begin
        #1us;
        polls++;
      end while (env.scb.frames_passed < 4 && polls < 100);
    end

    verify_bridge_counters(bringup_seq, 4);
    phase.drop_objection(this);
  endtask
endclass

class kcu105_rand_frame_test extends kcu105_base_test;
  `uvm_component_utils(kcu105_rand_frame_test)

  function new(string name = "kcu105_rand_frame_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    kcu105_bringup_seq       bringup_seq;
    kcu105_sgmii_traffic_seq traffic_seq;

    phase.raise_objection(this);
    start_mdio_slave();

    bringup_seq = kcu105_bringup_seq::type_id::create("bringup_seq");
    bringup_seq.enable_an = env.enable_an;
    bringup_seq.start(env.axi_agent.sqr);

    wait_for_sgmii_link(bringup_seq);

    traffic_seq = kcu105_sgmii_traffic_seq::type_id::create("traffic_seq");
    traffic_seq.num_frames = 12;
    traffic_seq.start(env.sgmii_rx_agent.sequencer);

    begin
      int unsigned polls = 0;
      do begin
        #1us;
        polls++;
      end while (env.scb.frames_passed < 12 && polls < 200);
    end

    verify_bridge_counters(bringup_seq, 12);
    phase.drop_objection(this);
  endtask
endclass

`endif
