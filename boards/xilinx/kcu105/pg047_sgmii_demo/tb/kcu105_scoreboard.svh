`ifndef KCU105_SCOREBOARD_SVH
`define KCU105_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_exp)
`uvm_analysis_imp_decl(_act)

class kcu105_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(kcu105_scoreboard)

  uvm_analysis_imp_exp #(sgmii_seq_item, kcu105_scoreboard) exp_imp;
  uvm_analysis_imp_act #(sgmii_seq_item, kcu105_scoreboard) act_imp;

  sgmii_seq_item exp_q[$];
  int unsigned   frames_passed = 0;
  int unsigned   frames_failed = 0;

  function new(string name = "kcu105_scoreboard", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    exp_imp = new("exp_imp", this);
    act_imp = new("act_imp", this);
  endfunction

  function void write_exp(sgmii_seq_item tr);
    sgmii_seq_item clone_tr;
    $cast(clone_tr, tr.clone());
    // Swap the src and dst MACs
    if (clone_tr.payload.size() >= 12) begin
      for (int i = 0; i < 6; i++) begin
        byte unsigned tmp       = clone_tr.payload[i];
        clone_tr.payload[i]     = clone_tr.payload[i + 6];
        clone_tr.payload[i + 6] = tmp;
      end
    end
    exp_q.push_back(clone_tr);
  endfunction

  function void write_act(sgmii_seq_item tr);
    sgmii_seq_item exp_tr;
    if (exp_q.size() == 0) begin
      `uvm_error("SCB", $sformatf("Unexpected TX frame received with empty expected queue: %s", tr.convert2string()))
      frames_failed++;
      return;
    end
    exp_tr = exp_q.pop_front();
    if (tr.payload.size() != exp_tr.payload.size()) begin
      `uvm_error("SCB", $sformatf("Length mismatch: expected %0d bytes, got %0d bytes",
        exp_tr.payload.size(), tr.payload.size()))
      frames_failed++;
      return;
    end
    foreach (exp_tr.payload[i]) begin
      if (tr.payload[i] !== exp_tr.payload[i]) begin
        `uvm_error("SCB", $sformatf("Byte[%0d] mismatch: expected 0x%02h, got 0x%02h",
          i, exp_tr.payload[i], tr.payload[i]))
        frames_failed++;
        return;
      end
    end
    frames_passed++;
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf(
      "Scoreboard Summary: Frames Passed=%0d, Frames Failed=%0d, Unmatched=%0d",
      frames_passed, frames_failed, exp_q.size()), UVM_LOW)
    if (frames_failed != 0 || exp_q.size() != 0) begin
      `uvm_error("SCB_REPORT", "Scoreboard detected mismatched or dropped frames!")
    end
  endfunction
endclass

`endif
