`ifndef AXIS_SCOREBOARD_SVH
`define AXIS_SCOREBOARD_SVH

`uvm_analysis_imp_decl(_exp)
`uvm_analysis_imp_decl(_act)

class axis_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axis_scoreboard)

  uvm_analysis_imp_exp #(axis_seq_item, axis_scoreboard) exp_export;
  uvm_analysis_imp_act #(axis_seq_item, axis_scoreboard) act_export;

  axis_seq_item exp_q[$];

  // Bus widths used to mask upper unused bits of 1024-bit max vectors
  int data_width = 64;
  int id_width   = 4;
  int dest_width = 4;
  int user_width = 8;

  int unsigned beats_passed   = 0;
  int unsigned beats_failed   = 0;
  int unsigned packets_passed = 0;

  local event beat_checked_ev;

  function new(string name = "axis_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    exp_export = new("exp_export", this);
    act_export = new("act_export", this);
  endfunction

  virtual task wait_for_beats(int unsigned expected_beats);
    while ((beats_passed + beats_failed) < expected_beats) begin
      @(beat_checked_ev);
    end
  endtask

  virtual function void write_exp(axis_seq_item tr);
    axis_seq_item tr_copy;
    int keep_width = (data_width / 8) > 0 ? (data_width / 8) : 1;

    $cast(tr_copy, tr.clone());

    // Mask upper unused bits using $bits() so no preprocessor macros are needed
    for (int i = data_width; i < $bits(tr_copy.tdata); i++) tr_copy.tdata[i] = 1'b0;
    for (int i = keep_width; i < $bits(tr_copy.tkeep); i++) begin
      tr_copy.tkeep[i] = 1'b0;
      tr_copy.tstrb[i] = 1'b0;
    end
    for (int i = id_width;   i < $bits(tr_copy.tid);   i++) tr_copy.tid[i]   = 1'b0;
    for (int i = dest_width; i < $bits(tr_copy.tdest); i++) tr_copy.tdest[i] = 1'b0;
    for (int i = user_width; i < $bits(tr_copy.tuser); i++) tr_copy.tuser[i] = 1'b0;

    exp_q.push_back(tr_copy);
  endfunction

  virtual function void write_act(axis_seq_item act_tr);
    axis_seq_item exp_tr;

    if (exp_q.size() == 0) begin
      `uvm_error("SCB_UNDERFLOW", $sformatf("Unexpected beat observed on bus: %s", act_tr.convert2string()))
      beats_failed++;
      -> beat_checked_ev;
      return;
    end

    exp_tr = exp_q.pop_front();

    if ((act_tr.tdata === exp_tr.tdata) &&
        (act_tr.tkeep === exp_tr.tkeep) &&
        (act_tr.tstrb === exp_tr.tstrb) &&
        (act_tr.tlast === exp_tr.tlast) &&
        (act_tr.tid   === exp_tr.tid)   &&
        (act_tr.tdest === exp_tr.tdest) &&
        (act_tr.tuser === exp_tr.tuser)) begin
      beats_passed++;
      if (act_tr.tlast) packets_passed++;
      `uvm_info("SCB_PASS", $sformatf("Beat #%0d matched: TDATA=0x%016h TLAST=%0b",
                beats_passed + beats_failed, act_tr.tdata[63:0], act_tr.tlast), UVM_MEDIUM)
    end else begin
      beats_failed++;
      `uvm_error("SCB_FAIL", $sformatf("Beat #%0d mismatch!\n  EXP: %s\n  ACT: %s",
                 beats_passed + beats_failed, exp_tr.convert2string(), act_tr.convert2string()))
    end

    -> beat_checked_ev;
  endfunction

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("Scoreboard Summary: Beats Passed=%0d, Beats Failed=%0d, Packets Completed=%0d, Unmatched=%0d",
              beats_passed, beats_failed, packets_passed, exp_q.size()), UVM_LOW)
    if (beats_failed > 0 || beats_passed == 0 || exp_q.size() != 0) begin
      `uvm_error("SCB_REPORT", "AXI4-Stream Scoreboard verification FAILED!")
    end
  endfunction
endclass

`endif
