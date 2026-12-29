`ifndef KCU105_SCOREBOARD_SVH
`define KCU105_SCOREBOARD_SVH

class kcu105_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(kcu105_scoreboard)

  uvm_analysis_imp #(sgmii_seq_item, kcu105_scoreboard) act_imp;

  typedef byte unsigned frame_bytes_t[];
  frame_bytes_t exp_q[$];
  int unsigned  frames_passed = 0;
  int unsigned  frames_failed = 0;

  function new(string name = "kcu105_scoreboard", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_imp = new("act_imp", this);
  endfunction

  function void expect_frame(byte unsigned frame_bytes[]);
    exp_q.push_back(frame_bytes);
  endfunction

  task wait_for_expected();
    wait (exp_q.size() == 0);
  endtask

  function void write(sgmii_seq_item tr);
    frame_bytes_t exp_bytes;
    if (exp_q.size() == 0) begin
      `uvm_error("SCB", $sformatf("Unexpected TX frame received (%0d bytes): %s",
        tr.payload.size(), tr.convert2string()))
      frames_failed++;
      return;
    end
    exp_bytes = exp_q.pop_front();
    if (tr.payload.size() != exp_bytes.size()) begin
      `uvm_error("SCB", $sformatf("Length mismatch: expected %0d bytes, got %0d bytes",
        exp_bytes.size(), tr.payload.size()))
      frames_failed++;
      return;
    end
    foreach (exp_bytes[i]) begin
      // Skip byte 15 (seq_num assigned by axis_gmii_bridge TX)
      if (i == 15) continue;
      if (tr.payload[i] !== exp_bytes[i]) begin
        `uvm_error("SCB", $sformatf("Byte[%0d] mismatch: expected 0x%02h, got 0x%02h",
          i, exp_bytes[i], tr.payload[i]))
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
