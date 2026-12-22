`ifndef AXIS_GMII_SCOREBOARD_SVH
`define AXIS_GMII_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_s_axis_exp)
`uvm_analysis_imp_decl(_gmii_tx_act)
`uvm_analysis_imp_decl(_gmii_rx_exp)
`uvm_analysis_imp_decl(_m_axis_act)

class axis_gmii_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axis_gmii_scoreboard)

  uvm_analysis_imp_s_axis_exp  #(axis_seq_item, axis_gmii_scoreboard) s_axis_exp_export;
  uvm_analysis_imp_gmii_tx_act #(gmii_seq_item, axis_gmii_scoreboard) gmii_tx_act_export;
  uvm_analysis_imp_gmii_rx_exp #(gmii_seq_item, axis_gmii_scoreboard) gmii_rx_exp_export;
  uvm_analysis_imp_m_axis_act  #(axis_seq_item, axis_gmii_scoreboard) m_axis_act_export;

  // Dynamic configuration mirrored from test sequences
  bit [47:0]   local_mac       = 48'h02_00_00_00_00_01;
  bit [47:0]   remote_mac      = 48'h02_00_00_00_00_02;
  bit          promiscuous     = 1'b0;
  bit          pass_bad_frames = 1'b0;
  bit          check_tx_seq    = 1'b1;

  // Expected queues
  gmii_seq_item tx_exp_q[$];
  byte unsigned rx_exp_pkt_q[$][$];
  bit           rx_exp_tuser_q[$];

  // TX & RX assembly buffers
  byte unsigned tx_beat_buf[$];
  bit           tx_is_sop  = 1'b1;
  bit [7:0]     tx_exp_seq = 8'd0;

  byte unsigned rx_reasm_buf[$];
  bit [7:0]     rx_exp_seq  = 8'd0;
  bit           rx_seq_init = 1'b0;

  // Counters & DFT predictions
  int unsigned tx_pass_cnt       = 0;
  int unsigned tx_fail_cnt       = 0;
  int unsigned rx_pass_cnt       = 0;
  int unsigned rx_fail_cnt       = 0;
  int unsigned exp_tx_pkt_cnt    = 0;
  int unsigned exp_rx_pkt_cnt    = 0;
  int unsigned exp_drop_crc_cnt  = 0;
  int unsigned exp_drop_mac_cnt  = 0;
  int unsigned exp_drop_type_cnt = 0;
  int unsigned exp_seq_err_cnt   = 0;
  int unsigned exp_flow_rx_cnt   = 0;
  int unsigned obs_flow_tx_cnt   = 0;

  event        item_checked_ev;

  function new(string name = "axis_gmii_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    s_axis_exp_export  = new("s_axis_exp_export",  this);
    gmii_tx_act_export = new("gmii_tx_act_export", this);
    gmii_rx_exp_export = new("gmii_rx_exp_export", this);
    m_axis_act_export  = new("m_axis_act_export",  this);
  endfunction

  function void reset_model();
    tx_exp_q.delete();
    rx_exp_pkt_q.delete();
    rx_exp_tuser_q.delete();
    tx_beat_buf.delete();
    rx_reasm_buf.delete();
    tx_is_sop         = 1'b1;
    tx_exp_seq        = 8'd0;
    rx_exp_seq        = 8'd0;
    rx_seq_init       = 1'b0;
    exp_tx_pkt_cnt    = 0;
    exp_rx_pkt_cnt    = 0;
    exp_drop_crc_cnt  = 0;
    exp_drop_mac_cnt  = 0;
    exp_drop_type_cnt = 0;
    exp_seq_err_cnt   = 0;
    exp_flow_rx_cnt   = 0;
    obs_flow_tx_cnt   = 0;
  endfunction

  local function void push_expected_tx_frag(bit is_sop, bit is_eop);
    gmii_seq_item exp_f   = gmii_seq_item::type_id::create("exp_tx_frame");
    int unsigned  plen    = tx_beat_buf.size();
    int unsigned  pad_len = (plen < 42) ? (42 - plen) : 0;

    exp_f.payload.delete();
    exp_f.payload.push_back(remote_mac[47:40]);
    exp_f.payload.push_back(remote_mac[39:32]);
    exp_f.payload.push_back(remote_mac[31:24]);
    exp_f.payload.push_back(remote_mac[23:16]);
    exp_f.payload.push_back(remote_mac[15:8]);
    exp_f.payload.push_back(remote_mac[7:0]);
    exp_f.payload.push_back(local_mac[47:40]);
    exp_f.payload.push_back(local_mac[39:32]);
    exp_f.payload.push_back(local_mac[31:24]);
    exp_f.payload.push_back(local_mac[23:16]);
    exp_f.payload.push_back(local_mac[15:8]);
    exp_f.payload.push_back(local_mac[7:0]);
    exp_f.payload.push_back(8'h88);
    exp_f.payload.push_back(8'hB5);
    exp_f.payload.push_back({6'b000000, is_sop, is_eop});
    exp_f.payload.push_back(tx_exp_seq);
    exp_f.payload.push_back(plen[15:8]);
    exp_f.payload.push_back(plen[7:0]);

    for (int unsigned i = 0; i < plen; i++) begin
      exp_f.payload.push_back(tx_beat_buf[i]);
    end
    for (int unsigned p = 0; p < pad_len; p++) begin
      exp_f.payload.push_back(8'h00);
    end
    exp_f.fcs = gmii_seq_item::calc_eth_crc32(exp_f.payload);
    tx_exp_q.push_back(exp_f);
    tx_exp_seq++;
    exp_tx_pkt_cnt++;
    tx_beat_buf.delete();
  endfunction

  // Path 1 Expected: S_AXIS beat
  virtual function void write_s_axis_exp(axis_seq_item tr);
    tx_beat_buf.push_back(tr.tdata[7:0]);
    if (tr.tlast || tx_beat_buf.size() == 1496) begin
      push_expected_tx_frag(tx_is_sop, tr.tlast);
      tx_is_sop = tr.tlast;
    end
  endfunction

  // Path 1 Actual: GMII TX frame
  virtual function void write_gmii_tx_act(gmii_seq_item act_tr);
    gmii_seq_item exp_tr;
    bit match = 1'b1;

    if (act_tr.payload.size() == 60 &&
        act_tr.payload[12] == 8'h88 && act_tr.payload[13] == 8'hB5 &&
        act_tr.payload[14][2] == 1'b1) begin
      obs_flow_tx_cnt++;
      `uvm_info("SCB_FLOW_TX", $sformatf("Observed bridge TX Flow-Control frame (op=2'b%02b)",
                act_tr.payload[14][4:3]), UVM_LOW)
      -> item_checked_ev;
      return;
    end

    if (tx_exp_q.size() == 0) begin
      `uvm_error("SCB_TX_UNEXP", $sformatf("Unexpected GMII TX frame (len=%0d)", act_tr.payload.size()))
      tx_fail_cnt++;
      -> item_checked_ev;
      return;
    end

    exp_tr = tx_exp_q.pop_front();
    if (act_tr.crc_error || act_tr.payload.size() != exp_tr.payload.size()) begin
      `uvm_error("SCB_TX_FAIL", $sformatf("GMII TX length/CRC mismatch: EXP_LEN=%0d ACT_LEN=%0d CRC_ERR=%0b",
                 exp_tr.payload.size(), act_tr.payload.size(), act_tr.crc_error))
      match = 1'b0;
    end else begin
      foreach (exp_tr.payload[i]) begin
        if (i == 15 && !check_tx_seq) continue;
        if (act_tr.payload[i] !== exp_tr.payload[i]) begin
          `uvm_error("SCB_TX_FAIL", $sformatf("GMII TX byte[%0d] mismatch: EXP=0x%02h ACT=0x%02h",
                     i, exp_tr.payload[i], act_tr.payload[i]))
          match = 1'b0;
          break;
        end
      end
    end

    if (match) tx_pass_cnt++;
    else       tx_fail_cnt++;
    -> item_checked_ev;
  endfunction

  // Path 2 Expected: GMII RX frame
  virtual function void write_gmii_rx_exp(gmii_seq_item tr);
    bit [47:0]   dst_mac;
    bit [15:0]   ethertype;
    bit [7:0]    flags;
    bit [7:0]    seq_num;
    int unsigned plen;
    bit          mac_ok, type_ok, len_ok, crc_ok, is_ctrl;

    if (tr.payload.size() < 18) begin
      exp_drop_type_cnt++;
      return;
    end

    dst_mac   = {tr.payload[0], tr.payload[1], tr.payload[2], tr.payload[3], tr.payload[4], tr.payload[5]};
    ethertype = {tr.payload[12], tr.payload[13]};
    flags     = tr.payload[14];
    seq_num   = tr.payload[15];
    plen      = {tr.payload[16], tr.payload[17]};
    is_ctrl   = flags[2];

    mac_ok  = promiscuous || (dst_mac == local_mac);
    type_ok = (ethertype == 16'h88B5);
    len_ok  = is_ctrl ? (plen == 0) : (plen >= 1 && plen <= 1496 && (18 + plen <= tr.payload.size()));
    crc_ok  = (!tr.inject_crc_err) && (!tr.inject_tx_er);

    if (!mac_ok) begin
      exp_drop_mac_cnt++;
    end else if (!type_ok || !len_ok) begin
      exp_drop_type_cnt++;
    end else if (!crc_ok) begin
      exp_drop_crc_cnt++;
    end else if (is_ctrl) begin
      exp_flow_rx_cnt++;
      return;
    end else begin
      if (flags[0]) exp_rx_pkt_cnt++;
      if (rx_seq_init && seq_num != rx_exp_seq) exp_seq_err_cnt++;
      rx_exp_seq  = seq_num + 8'd1;
      rx_seq_init = 1'b1;
    end

    if ((mac_ok && type_ok && len_ok && crc_ok && !is_ctrl) ||
        (pass_bad_frames && !is_ctrl && plen >= 1 && (18 + plen <= tr.payload.size()))) begin
      for (int unsigned i = 0; i < plen; i++) begin
        rx_reasm_buf.push_back(tr.payload[18 + i]);
      end
      if (flags[0]) begin
        rx_exp_pkt_q.push_back(rx_reasm_buf);
        rx_exp_tuser_q.push_back(!(mac_ok && type_ok && len_ok && crc_ok));
        rx_reasm_buf.delete();
      end
    end
  endfunction

  // Path 2 Actual: M_AXIS beat
  byte unsigned rx_act_buf[$];
  virtual function void write_m_axis_act(axis_seq_item act_tr);
    rx_act_buf.push_back(act_tr.tdata[7:0]);
    if (act_tr.tlast) begin
      byte unsigned exp_pkt[$];
      bit exp_tuser;
      bit match = 1'b1;

      if (rx_exp_pkt_q.size() == 0) begin
        `uvm_error("SCB_RX_UNEXP", $sformatf("Unexpected M_AXIS packet (len=%0d)", rx_act_buf.size()))
        rx_fail_cnt++;
        rx_act_buf.delete();
        -> item_checked_ev;
        return;
      end

      exp_pkt   = rx_exp_pkt_q.pop_front();
      exp_tuser = rx_exp_tuser_q.pop_front();

      if (act_tr.tuser[0] !== exp_tuser) begin
        `uvm_error("SCB_RX_FAIL", $sformatf("M_AXIS TUSER mismatch: EXP=%0b ACT=%0b", exp_tuser, act_tr.tuser[0]))
        match = 1'b0;
      end
      if (rx_act_buf.size() != exp_pkt.size()) begin
        `uvm_error("SCB_RX_FAIL", $sformatf("M_AXIS packet length mismatch: EXP=%0d ACT=%0d", exp_pkt.size(), rx_act_buf.size()))
        match = 1'b0;
      end else begin
        foreach (exp_pkt[i]) begin
          if (rx_act_buf[i] !== exp_pkt[i]) begin
            `uvm_error("SCB_RX_FAIL", $sformatf("M_AXIS byte[%0d] mismatch: EXP=0x%02h ACT=0x%02h", i, exp_pkt[i], rx_act_buf[i]))
            match = 1'b0;
            break;
          end
        end
      end

      if (match) rx_pass_cnt++;
      else       rx_fail_cnt++;
      rx_act_buf.delete();
      -> item_checked_ev;
    end
  endfunction

  task wait_for_counts(int unsigned exp_tx, int unsigned exp_rx);
    fork
      begin
        while ((tx_pass_cnt + tx_fail_cnt) < exp_tx ||
               (rx_pass_cnt + rx_fail_cnt) < exp_rx) begin
          @(item_checked_ev);
        end
      end
      begin
        #50us;
        `uvm_fatal("SCB_TIMEOUT", $sformatf("Timeout waiting for counts: TX=%0d/%0d (exp_q=%0d), RX=%0d/%0d (exp_q=%0d, act_buf=%0d)",
                   tx_pass_cnt + tx_fail_cnt, exp_tx, tx_exp_q.size(),
                   rx_pass_cnt + rx_fail_cnt, exp_rx, rx_exp_pkt_q.size(), rx_act_buf.size()))
      end
    join_any
    disable fork;
  endtask

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("AXIS-GMII Bridge Summary: TX_Frames [Pass=%0d, Fail=%0d, Unmatched=%0d] | RX_Pkts [Pass=%0d, Fail=%0d, Unmatched=%0d]",
              tx_pass_cnt, tx_fail_cnt, tx_exp_q.size(),
              rx_pass_cnt, rx_fail_cnt, rx_exp_pkt_q.size()), UVM_LOW)
    if (tx_fail_cnt > 0 || rx_fail_cnt > 0 || tx_exp_q.size() > 0 || rx_exp_pkt_q.size() > 0) begin
      `uvm_error("SCB_REPORT", "AXIS-GMII Bridge Scoreboard Verification FAILED!")
    end
  endfunction
endclass

`endif
