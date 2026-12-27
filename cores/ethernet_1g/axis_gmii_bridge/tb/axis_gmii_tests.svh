`ifndef AXIS_GMII_TESTS_SVH
`define AXIS_GMII_TESTS_SVH

class axis_gmii_base_test extends uvm_test;
  `uvm_component_utils(axis_gmii_base_test)

  axis_gmii_env  env;
  axil_agent_cfg axil_cfg;
  axis_agent_cfg s_axis_cfg;
  axis_agent_cfg m_axis_cfg;
  gmii_agent_cfg gmii_rx_cfg;
  gmii_agent_cfg gmii_tx_cfg;

  function new(string name = "axis_gmii_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    axil_cfg             = axil_agent_cfg::type_id::create("axil_cfg");
    axil_cfg.mode        = AXIL_MODE_MASTER;
    axil_cfg.has_monitor = 1'b0;
    axil_cfg.inst_name   = "axil_if";

    s_axis_cfg             = axis_agent_cfg::type_id::create("s_axis_cfg");
    s_axis_cfg.mode        = AXIS_MODE_MASTER;
    s_axis_cfg.has_monitor = 1'b0;
    s_axis_cfg.idle_mode   = AXIS_IDLE_ZERO;
    s_axis_cfg.inst_name   = "s_axis_if";

    m_axis_cfg                 = axis_agent_cfg::type_id::create("m_axis_cfg");
    m_axis_cfg.mode            = AXIS_MODE_SLAVE;
    m_axis_cfg.has_monitor     = 1'b1;
    m_axis_cfg.tready_mode     = AXIS_TREADY_ALWAYS_HIGH;
    m_axis_cfg.tready_high_pct = 100;
    m_axis_cfg.inst_name       = "m_axis_if";

    gmii_rx_cfg             = gmii_agent_cfg::type_id::create("gmii_rx_cfg");
    gmii_rx_cfg.mode        = GMII_MODE_MASTER;
    gmii_rx_cfg.has_monitor = 1'b0;
    gmii_rx_cfg.speed       = GMII_SPEED_1000M;
    gmii_rx_cfg.inst_name   = "gmii_rx_if";

    gmii_tx_cfg             = gmii_agent_cfg::type_id::create("gmii_tx_cfg");
    gmii_tx_cfg.mode        = GMII_MODE_MONITOR;
    gmii_tx_cfg.has_monitor = 1'b1;
    gmii_tx_cfg.speed       = GMII_SPEED_1000M;
    gmii_tx_cfg.inst_name   = "gmii_tx_if";

    uvm_config_db#(axil_agent_cfg)::set(this, "env", "axil_cfg",    axil_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "env", "s_axis_cfg",  s_axis_cfg);
    uvm_config_db#(axis_agent_cfg)::set(this, "env", "m_axis_cfg",  m_axis_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "env", "gmii_rx_cfg", gmii_rx_cfg);
    uvm_config_db#(gmii_agent_cfg)::set(this, "env", "gmii_tx_cfg", gmii_tx_cfg);

    env = axis_gmii_env::type_id::create("env", this);
  endfunction

  task axil_write(logic [7:0] addr, logic [31:0] data);
    bridge_axil_rw_seq seq = bridge_axil_rw_seq::type_id::create("axil_wr");
    seq.op   = AXIL_WRITE;
    seq.addr = {24'h0, addr};
    seq.data = data;
    seq.start(env.axil_agt.sequencer);
  endtask

  task axil_read(logic [7:0] addr, output logic [31:0] data);
    bridge_axil_rw_seq seq = bridge_axil_rw_seq::type_id::create("axil_rd");
    seq.op   = AXIL_READ;
    seq.addr = {24'h0, addr};
    seq.start(env.axil_agt.sequencer);
    data = seq.data;
  endtask

  task wait_bridge_ready();
    logic [31:0] sts;
    do begin
      axil_read(8'h04, sts);
    end while (sts[3] !== 1'b1 || sts[5] !== 1'b1);
  endtask

  task send_gmii_tunnel_pkt(
    byte unsigned pkt_data[$],
    ref bit [7:0] seq_cnt,
    input bit [47:0] dst_mac   = 48'h02_00_00_00_00_01,
    input bit [15:0] ethertype = 16'h88B5,
    input bit        bad_crc   = 1'b0,
    input bit        rx_er     = 1'b0,
    input bit        ov_plen   = 1'b0,
    input bit [15:0] cust_plen = 16'd0
  );
    int unsigned total  = pkt_data.size();
    int unsigned offset = 0;
    int unsigned chunk;
    if (total == 0) begin
      bridge_gmii_frame_seq fseq = bridge_gmii_frame_seq::type_id::create("gmii_zero_frm");
      fseq.dst_mac        = dst_mac;
      fseq.ethertype      = ethertype;
      fseq.is_sop         = 1'b1;
      fseq.is_eop         = 1'b1;
      fseq.seq_num        = seq_cnt++;
      fseq.override_plen  = ov_plen;
      fseq.custom_plen    = cust_plen;
      fseq.inject_crc_err = bad_crc;
      fseq.inject_rx_er   = rx_er;
      fseq.start(env.gmii_rx_agt.sequencer);
      return;
    end

    while (offset < total) begin
      bridge_gmii_frame_seq fseq = bridge_gmii_frame_seq::type_id::create("gmii_frm");
      chunk = ((total - offset) > 1496) ? 1496 : (total - offset);
      for (int unsigned i = 0; i < chunk; i++) begin
        fseq.data_bytes.push_back(pkt_data[offset + i]);
      end
      fseq.dst_mac        = dst_mac;
      fseq.ethertype      = ethertype;
      fseq.is_sop         = (offset == 0);
      fseq.is_eop         = ((offset + chunk) == total);
      fseq.seq_num        = seq_cnt++;
      fseq.override_plen  = ov_plen;
      fseq.custom_plen    = cust_plen;
      fseq.inject_crc_err = bad_crc;
      fseq.inject_rx_er   = rx_er;
      fseq.start(env.gmii_rx_agt.sequencer);
      offset += chunk;
    end
  endtask

  task verify_dft_counters();
    logic [31:0] val;
    axil_read(8'h20, val);
    if (val !== env.scoreboard.exp_tx_pkt_cnt)
      `uvm_error("DFT_CNT", $sformatf("TX_PKT_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_tx_pkt_cnt, val))
    axil_read(8'h24, val);
    if (val !== env.scoreboard.exp_rx_pkt_cnt)
      `uvm_error("DFT_CNT", $sformatf("RX_PKT_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_rx_pkt_cnt, val))
    axil_read(8'h28, val);
    if (val !== env.scoreboard.exp_drop_crc_cnt)
      `uvm_error("DFT_CNT", $sformatf("DROP_CRC_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_drop_crc_cnt, val))
    axil_read(8'h2C, val);
    if (val !== env.scoreboard.exp_drop_mac_cnt)
      `uvm_error("DFT_CNT", $sformatf("DROP_MAC_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_drop_mac_cnt, val))
    axil_read(8'h30, val);
    if (val !== env.scoreboard.exp_drop_type_cnt)
      `uvm_error("DFT_CNT", $sformatf("DROP_TYPE_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_drop_type_cnt, val))
    axil_read(8'h34, val);
    if (val !== env.scoreboard.exp_seq_err_cnt)
      `uvm_error("DFT_CNT", $sformatf("SEQ_ERR_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_seq_err_cnt, val))
    axil_read(8'h38, val);
    if (val[31:16] !== env.scoreboard.exp_flow_rx_cnt[15:0])
      `uvm_error("DFT_CNT", $sformatf("FLOW_RX_CNT mismatch: EXP=%0d ACT=%0d", env.scoreboard.exp_flow_rx_cnt, val[31:16]))
  endtask

  task start_m_axis_slave(int unsigned max_idle = 0);
    bridge_axis_slave_resp_seq slv_seq = bridge_axis_slave_resp_seq::type_id::create("slv_seq");
    slv_seq.max_idle_cyc = max_idle;
    fork
      slv_seq.start(env.m_axis_agt.sequencer);
    join_none
  endtask
endclass

// Test 1: Register R/W + Bidirectional Smoke Test
class axis_gmii_smoke_test extends axis_gmii_base_test;
  `uvm_component_utils(axis_gmii_smoke_test)

  function new(string name = "axis_gmii_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    bridge_axis_pkt_seq tx_seq;
    byte unsigned       rx_pkt[$];
    bit [7:0]           rx_seq = 8'd0;
    logic [31:0]        rd_val;

    phase.raise_objection(this);
    wait_bridge_ready();
    start_m_axis_slave();

    env.scoreboard.local_mac  = 48'h02_11_22_33_44_55;
    env.scoreboard.remote_mac = 48'h02_AA_BB_CC_DD_EE;
    axil_write(8'h08, 32'h2233_4455);
    axil_write(8'h0C, 32'h0000_0211);
    axil_write(8'h10, 32'hBBCC_DDEE);
    axil_write(8'h14, 32'h0000_02AA);
    axil_read(8'h08, rd_val);
    if (rd_val !== 32'h2233_4455) `uvm_error("REG_CHK", "LOCAL_MAC_LO readback mismatch")
    axil_read(8'h3C, rd_val);
    if (rd_val !== 32'h0001_388B) begin
      `uvm_error("REG_CHK", $sformatf("LINK_INFO (0x3C) mismatch: expected 0x0001388B, got 0x%08h", rd_val))
    end

    tx_seq = bridge_axis_pkt_seq::type_id::create("tx_seq");
    tx_seq.pkt_len = 64;
    for (int i = 0; i < 64; i++) rx_pkt.push_back(8'hA0 + i[7:0]);

    fork
      tx_seq.start(env.s_axis_agt.sequencer);
      send_gmii_tunnel_pkt(rx_pkt, rx_seq, 48'h02_11_22_33_44_55);
    join

    env.scoreboard.wait_for_counts(1, 1);
    verify_dft_counters();
    phase.drop_objection(this);
  endtask
endclass

// Test 2: 1-Byte Pad Boundary -> 1496B MTU -> 3200B Multi-Frame Fragmentation Sweep
class axis_gmii_size_sweep_test extends axis_gmii_base_test;
  `uvm_component_utils(axis_gmii_size_sweep_test)

  function new(string name = "axis_gmii_size_sweep_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    int unsigned sizes[5] = '{1, 42, 1496, 1497, 3200};
    bit [7:0]    rx_seq   = 8'd0;

    phase.raise_objection(this);
    wait_bridge_ready();
    start_m_axis_slave();

    fork
      begin
        foreach (sizes[i]) begin
          bridge_axis_pkt_seq tseq = bridge_axis_pkt_seq::type_id::create($sformatf("tx_sz_%0d", i));
          tseq.pkt_len = sizes[i];
          tseq.start(env.s_axis_agt.sequencer);
        end
      end
      begin
        foreach (sizes[i]) begin
          byte unsigned rp[$];
          for (int unsigned b = 0; b < sizes[i]; b++) rp.push_back($urandom());
          send_gmii_tunnel_pkt(rp, rx_seq);
        end
      end
    join

    env.scoreboard.wait_for_counts(8, 5);
    verify_dft_counters();
    phase.drop_objection(this);
  endtask
endclass

// Test 3: Backpressure Stress (M_AXIS_TREADY random stalls + S_AXIS_TVALID bubbles)
class axis_gmii_backpressure_test extends axis_gmii_base_test;
  `uvm_component_utils(axis_gmii_backpressure_test)

  function new(string name = "axis_gmii_backpressure_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    m_axis_cfg.tready_mode     = AXIS_TREADY_FREE_RUNNING_RAND;
    m_axis_cfg.tready_high_pct = 45;
  endfunction

  virtual task run_phase(uvm_phase phase);
    bit [7:0] rx_seq = 8'd0;
    phase.raise_objection(this);
    wait_bridge_ready();
    start_m_axis_slave();

    fork
      begin
        for (int i = 0; i < 6; i++) begin
          bridge_axis_pkt_seq tseq = bridge_axis_pkt_seq::type_id::create($sformatf("bp_tx_%0d", i));
          tseq.pkt_len      = 120 + i * 40;
          tseq.max_idle_cyc = 3;
          tseq.start(env.s_axis_agt.sequencer);
        end
      end
      begin
        for (int i = 0; i < 6; i++) begin
          byte unsigned rp[$];
          for (int b = 0; b < (120 + i * 40); b++) rp.push_back(b[7:0] ^ i[7:0]);
          send_gmii_tunnel_pkt(rp, rx_seq);
        end
      end
    join

    env.scoreboard.wait_for_counts(6, 6);
    verify_dft_counters();
    phase.drop_objection(this);
  endtask
endclass

// Test 4: XON / XOFF Pause Control, Auto-XOFF Watermarks & Watchdog Recovery
class axis_gmii_flow_ctrl_test extends axis_gmii_base_test;
  `uvm_component_utils(axis_gmii_flow_ctrl_test)

  function new(string name = "axis_gmii_flow_ctrl_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    bridge_gmii_frame_seq ctrl_seq;
    bridge_axis_pkt_seq   tx_seq;
    byte unsigned         rx_pkt[$];
    bit [7:0]             rx_seq = 8'd0;
    logic [31:0]          sts;

    phase.raise_objection(this);
    wait_bridge_ready();

    axil_write(8'h1C, 32'd400);
    axil_write(8'h18, {4'h0, 12'd16, 4'h0, 12'd64});

    ctrl_seq = bridge_gmii_frame_seq::type_id::create("xoff_in");
    ctrl_seq.is_ctrl = 1'b1;
    ctrl_seq.ctrl_op = 2'b01;
    ctrl_seq.start(env.gmii_rx_agt.sequencer);

    do begin
      axil_read(8'h04, sts);
    end while (sts[0] !== 1'b1);

    tx_seq = bridge_axis_pkt_seq::type_id::create("paused_tx");
    tx_seq.pkt_len = 64;
    tx_seq.start(env.s_axis_agt.sequencer);
    env.scoreboard.wait_for_counts(1, 0);

    // Before starting M_AXIS slave (m_axis_tready == 0), send 100-byte RX packet -> exceeds high_wm=64 -> auto-XOFF
    for (int i = 0; i < 100; i++) rx_pkt.push_back(i[7:0]);
    send_gmii_tunnel_pkt(rx_pkt, rx_seq);
    while (env.scoreboard.obs_flow_tx_cnt < 1) @(env.scoreboard.item_checked_ev);

    // Start M_AXIS slave -> drains RX FIFO below low_wm=16 -> emits auto-XON
    start_m_axis_slave();
    env.scoreboard.wait_for_counts(1, 1);
    while (env.scoreboard.obs_flow_tx_cnt < 2) @(env.scoreboard.item_checked_ev);

    verify_dft_counters();
    phase.drop_objection(this);
  endtask
endclass

// Test 5: DFT Error Injection (Bad MAC, Wrong EtherType, Bad CRC, gmii_rx_er, Seq Gap & TUSER Mode)
class axis_gmii_err_inject_test extends axis_gmii_base_test;
  `uvm_component_utils(axis_gmii_err_inject_test)

  function new(string name = "axis_gmii_err_inject_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);
    byte unsigned pkt[$];
    bit [7:0]     rx_seq = 8'd0;

    phase.raise_objection(this);
    wait_bridge_ready();
    start_m_axis_slave();
    for (int i = 0; i < 64; i++) pkt.push_back(8'h30 + i[7:0]);

    send_gmii_tunnel_pkt(pkt, rx_seq);
    send_gmii_tunnel_pkt(pkt, rx_seq, 48'h02_FF_EE_DD_CC_BB);
    send_gmii_tunnel_pkt(pkt, rx_seq, 48'h02_00_00_00_00_01, 16'h0806);
    send_gmii_tunnel_pkt(pkt, rx_seq, 48'h02_00_00_00_00_01, 16'h88B5, 1'b1, 1'b0);
    send_gmii_tunnel_pkt(pkt, rx_seq, 48'h02_00_00_00_00_01, 16'h88B5, 1'b0, 1'b1);
    rx_seq += 8'd3;
    send_gmii_tunnel_pkt(pkt, rx_seq);

    env.scoreboard.wait_for_counts(0, 2);
    verify_dft_counters();

    env.scoreboard.pass_bad_frames = 1'b1;
    axil_write(8'h00, 32'h0000_0017);
    send_gmii_tunnel_pkt(pkt, rx_seq, 48'h02_00_00_00_00_01, 16'h88B5, 1'b1, 1'b0);

    env.scoreboard.wait_for_counts(0, 3);
    verify_dft_counters();
    phase.drop_objection(this);
  endtask
endclass

`endif
