`ifndef GMII_SCOREBOARD_SVH
`define GMII_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_exp)
`uvm_analysis_imp_decl(_act)

class gmii_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(gmii_scoreboard)

  uvm_analysis_imp_exp #(gmii_seq_item, gmii_scoreboard) exp_export;
  uvm_analysis_imp_act #(gmii_seq_item, gmii_scoreboard) act_export;

  gmii_seq_item exp_q[$];

  int unsigned frames_passed = 0;
  int unsigned frames_failed = 0;

  local event frame_checked_ev;

  function new(string name = "gmii_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    exp_export = new("exp_export", this);
    act_export = new("act_export", this);
  endfunction

  virtual task wait_for_frames(int unsigned expected_frames);
    while ((frames_passed + frames_failed) < expected_frames) begin
      @(frame_checked_ev);
    end
  endtask

  virtual function void write_exp(gmii_seq_item tr);
    gmii_seq_item tr_copy;
    $cast(tr_copy, tr.clone());
    exp_q.push_back(tr_copy);
  endfunction

  virtual function void write_act(gmii_seq_item act_tr);
    gmii_seq_item exp_tr;
    bit match = 1'b1;

    if (exp_q.size() == 0) begin
      `uvm_error("SCB_UNDERFLOW", $sformatf("Unexpected GMII frame observed: %s", act_tr.convert2string()))
      frames_failed++;
      -> frame_checked_ev;
      return;
    end

    exp_tr = exp_q.pop_front();

    if (act_tr.crc_error !== exp_tr.inject_crc_err) match = 1'b0;
    if (act_tr.er_detected !== exp_tr.inject_tx_er) match = 1'b0;
    if (act_tr.payload.size() != exp_tr.payload.size()) begin
      match = 1'b0;
    end else begin
      foreach (exp_tr.payload[i]) begin
        if (act_tr.payload[i] !== exp_tr.payload[i]) begin
          match = 1'b0;
          break;
        end
      end
    end

    if (match) begin
      frames_passed++;
      `uvm_info("SCB_PASS", $sformatf("Frame #%0d matched: %s", frames_passed + frames_failed, act_tr.convert2string()), UVM_MEDIUM)
    end else begin
      frames_failed++;
      `uvm_error("SCB_FAIL", $sformatf("Frame #%0d mismatch!\n  EXP: %s\n  ACT: %s",
                 frames_passed + frames_failed, exp_tr.convert2string(), act_tr.convert2string()))
    end

    -> frame_checked_ev;
  endfunction

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("Scoreboard Summary: Frames Passed=%0d, Frames Failed=%0d, Unmatched=%0d",
              frames_passed, frames_failed, exp_q.size()), UVM_LOW)
    if (frames_failed > 0 || frames_passed == 0 || exp_q.size() != 0) begin
      `uvm_error("SCB_REPORT", "GMII Scoreboard verification FAILED!")
    end
  endfunction
endclass

`endif
