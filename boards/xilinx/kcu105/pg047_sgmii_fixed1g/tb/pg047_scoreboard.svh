`ifndef PG047_SCOREBOARD_SVH
`define PG047_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_sgmii_rx_exp)
`uvm_analysis_imp_decl(_gmii_rx_act)
`uvm_analysis_imp_decl(_gmii_tx_exp)
`uvm_analysis_imp_decl(_sgmii_tx_act)

class pg047_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(pg047_scoreboard)

  uvm_analysis_imp_sgmii_rx_exp #(sgmii_seq_item, pg047_scoreboard) sgmii_exp_export;
  uvm_analysis_imp_gmii_rx_act  #(gmii_seq_item,  pg047_scoreboard) gmii_act_export;
  uvm_analysis_imp_gmii_tx_exp  #(gmii_seq_item,  pg047_scoreboard) gmii_exp_export;
  uvm_analysis_imp_sgmii_tx_act #(sgmii_seq_item, pg047_scoreboard) sgmii_act_export;

  sgmii_seq_item s2g_exp_q[$];
  gmii_seq_item  g2s_exp_q[$];

  int unsigned s2g_pass_cnt = 0;
  int unsigned s2g_fail_cnt = 0;
  int unsigned g2s_pass_cnt = 0;
  int unsigned g2s_fail_cnt = 0;
  event        frame_checked_ev;

  function new(string name = "pg047_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    sgmii_exp_export = new("sgmii_exp_export", this);
    gmii_act_export  = new("gmii_act_export",  this);
    gmii_exp_export  = new("gmii_exp_export",  this);
    sgmii_act_export = new("sgmii_act_export", this);
  endfunction

  // Direction 1: SGMII RX (Expected) -> PG047 -> GMII RX (Actual)
  virtual function void write_sgmii_rx_exp(sgmii_seq_item tr);
    sgmii_seq_item tr_cp;
    $cast(tr_cp, tr.clone());
    s2g_exp_q.push_back(tr_cp);
  endfunction

  virtual function void write_gmii_rx_act(gmii_seq_item act_tr);
    sgmii_seq_item exp_tr;
    bit exp_crc_err;
    bit match = 1'b1;

    if (s2g_exp_q.size() == 0) begin
      `uvm_error("SCB_S2G_UNEXP", $sformatf("Unexpected GMII RX frame: %s", act_tr.convert2string()))
      s2g_fail_cnt++;
      -> frame_checked_ev;
      return;
    end

    exp_tr      = s2g_exp_q.pop_front();
    exp_crc_err = exp_tr.inject_crc_err || exp_tr.inject_tx_er;

    if (act_tr.crc_error !== exp_crc_err) begin
      `uvm_error("SCB_S2G_FAIL", $sformatf("CRC error mismatch: EXP=%0b ACT=%0b", exp_crc_err, act_tr.crc_error))
      match = 1'b0;
    end

    if (act_tr.er_detected !== exp_tr.inject_tx_er) begin
      `uvm_error("SCB_S2G_FAIL", $sformatf("RX_ER mismatch: EXP=%0b ACT=%0b", exp_tr.inject_tx_er, act_tr.er_detected))
      match = 1'b0;
    end

    if (act_tr.payload.size() != exp_tr.payload.size()) begin
      `uvm_error("SCB_S2G_FAIL", $sformatf("Payload length mismatch: EXP=%0d ACT=%0d", exp_tr.payload.size(), act_tr.payload.size()))
      match = 1'b0;
    end else if (!exp_tr.inject_tx_er) begin
      foreach (exp_tr.payload[i]) begin
        if (act_tr.payload[i] !== exp_tr.payload[i]) begin
          `uvm_error("SCB_S2G_FAIL", $sformatf("Byte[%0d] mismatch: EXP=0x%02h ACT=0x%02h", i, exp_tr.payload[i], act_tr.payload[i]))
          match = 1'b0;
          break;
        end
      end
    end

    if (!exp_tr.inject_tx_er && (act_tr.fcs !== exp_tr.fcs)) begin
      `uvm_error("SCB_S2G_FAIL", $sformatf("FCS mismatch: EXP=0x%08h ACT=0x%08h", exp_tr.fcs, act_tr.fcs))
      match = 1'b0;
    end

    if (match) begin
      s2g_pass_cnt++;
      `uvm_info("SCB_S2G_PASS", $sformatf("SGMII->GMII Frame #%0d matched (LEN=%0d, FCS=0x%08h, CRC_ERR=%0b, ER=%0b)",
                s2g_pass_cnt + s2g_fail_cnt, act_tr.payload.size(), act_tr.fcs, act_tr.crc_error, act_tr.er_detected), UVM_LOW)
    end else begin
      s2g_fail_cnt++;
    end
    -> frame_checked_ev;
  endfunction

  // Direction 2: GMII TX (Expected) -> PG047 -> SGMII TX (Actual)
  virtual function void write_gmii_tx_exp(gmii_seq_item tr);
    gmii_seq_item tr_cp;
    $cast(tr_cp, tr.clone());
    g2s_exp_q.push_back(tr_cp);
  endfunction

  virtual function void write_sgmii_tx_act(sgmii_seq_item act_tr);
    gmii_seq_item exp_tr;
    bit           exp_crc_err;
    int unsigned  exp_len;
    bit match = 1'b1;

    if (g2s_exp_q.size() == 0) begin
      `uvm_error("SCB_G2S_UNEXP", $sformatf("Unexpected SGMII TX frame: %s", act_tr.convert2string()))
      g2s_fail_cnt++;
      -> frame_checked_ev;
      return;
    end

    exp_tr      = g2s_exp_q.pop_front();
    exp_crc_err = exp_tr.inject_crc_err || exp_tr.inject_tx_er;
    exp_len     = exp_tr.inject_tx_er ? (exp_tr.payload.size() - 1) : exp_tr.payload.size();

    if (act_tr.rep_error !== 1'b0) begin
      `uvm_error("SCB_G2S_FAIL", "SGMII 1.25 Gbaud symbol replication mismatch detected on TX stream")
      match = 1'b0;
    end

    if (act_tr.crc_error !== exp_crc_err) begin
      `uvm_error("SCB_G2S_FAIL", $sformatf("CRC error mismatch: EXP=%0b ACT=%0b", exp_crc_err, act_tr.crc_error))
      match = 1'b0;
    end

    if (act_tr.er_detected !== exp_tr.inject_tx_er) begin
      `uvm_error("SCB_G2S_FAIL", $sformatf("SGMII /V/ error symbol mismatch: EXP=%0b ACT=%0b", exp_tr.inject_tx_er, act_tr.er_detected))
      match = 1'b0;
    end

    if (act_tr.payload.size() != exp_len) begin
      `uvm_error("SCB_G2S_FAIL", $sformatf("Payload length mismatch: EXP=%0d ACT=%0d", exp_len, act_tr.payload.size()))
      match = 1'b0;
    end else if (!exp_tr.inject_tx_er) begin
      foreach (exp_tr.payload[i]) begin
        if (act_tr.payload[i] !== exp_tr.payload[i]) begin
          `uvm_error("SCB_G2S_FAIL", $sformatf("Byte[%0d] mismatch: EXP=0x%02h ACT=0x%02h", i, exp_tr.payload[i], act_tr.payload[i]))
          match = 1'b0;
          break;
        end
      end
    end

    if (!exp_tr.inject_tx_er && (act_tr.fcs !== exp_tr.fcs)) begin
      `uvm_error("SCB_G2S_FAIL", $sformatf("FCS mismatch: EXP=0x%08h ACT=0x%08h", exp_tr.fcs, act_tr.fcs))
      match = 1'b0;
    end

    if (match) begin
      g2s_pass_cnt++;
      `uvm_info("SCB_G2S_PASS", $sformatf("GMII->SGMII Frame #%0d matched (LEN=%0d, FCS=0x%08h, CRC_ERR=%0b, ER=%0b, REP_OK=1)",
                g2s_pass_cnt + g2s_fail_cnt, act_tr.payload.size(), act_tr.fcs, act_tr.crc_error, act_tr.er_detected), UVM_LOW)
    end else begin
      g2s_fail_cnt++;
    end
    -> frame_checked_ev;
  endfunction

  task wait_for_all_frames(int unsigned exp_s2g, int unsigned exp_g2s);
    while ((s2g_pass_cnt + s2g_fail_cnt) < exp_s2g ||
           (g2s_pass_cnt + g2s_fail_cnt) < exp_g2s) begin
      @(frame_checked_ev);
    end
  endtask

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("PG047 Fixed-1G Scoreboard Summary: SGMII->GMII [Pass=%0d, Fail=%0d, Unmatched=%0d] | GMII->SGMII [Pass=%0d, Fail=%0d, Unmatched=%0d]",
              s2g_pass_cnt, s2g_fail_cnt, s2g_exp_q.size(),
              g2s_pass_cnt, g2s_fail_cnt, g2s_exp_q.size()), UVM_LOW)
    if (s2g_fail_cnt > 0 || g2s_fail_cnt > 0 || s2g_exp_q.size() > 0 || g2s_exp_q.size() > 0) begin
      `uvm_error("SCB_REPORT", "PG047 Fixed-1G Bidirectional Scoreboard Verification FAILED!")
    end
  endfunction
endclass

`endif
