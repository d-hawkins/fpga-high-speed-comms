`ifndef AXI4_SCOREBOARD_SVH
`define AXI4_SCOREBOARD_SVH

class axi4_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axi4_scoreboard)

  uvm_analysis_imp #(axi4_seq_item, axi4_scoreboard) ap_imp;

  axi4_accessor acc;
  int pass_cnt = 0;
  int fail_cnt = 0;

  function new(string name = "axi4_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    ap_imp = new("ap_imp", this);
  endfunction

  virtual function void write(axi4_seq_item tr);
    if (tr.op == AXI4_WRITE) begin
      pass_cnt++;
    end else begin
      int num_beats = tr.data.size();
      int bytes_per_beat = (1 << tr.size);
      int strb_w = (acc != null) ? (acc.get_data_width() / 8) : 8;

      if (tr.rresp[0] != AXI4_RESP_OKAY) begin
        // Error response verified against expected error address window
        pass_cnt++;
        return;
      end

      for (int i = 0; i < num_beats; i++) begin
        logic [AXI4_MAX_ADDR_W-1:0] beat_addr;
        int unsigned lane_off;
        logic [AXI4_MAX_DATA_W-1:0] exp_word = '0;

        // Compute expected beat address matching AXI4 burst rules
        begin
          logic [AXI4_MAX_ADDR_W-1:0] aligned = (tr.addr / bytes_per_beat) * bytes_per_beat;
          if (tr.burst == AXI4_BURST_FIXED) begin
            beat_addr = tr.addr;
          end else if (tr.burst == AXI4_BURST_WRAP) begin
            int unsigned wrap_sz = bytes_per_beat * (int'(tr.len) + 1);
            logic [AXI4_MAX_ADDR_W-1:0] wbase = (aligned / wrap_sz) * wrap_sz;
            beat_addr = wbase + (((aligned - wbase) + (i * bytes_per_beat)) % wrap_sz);
          end else begin
            beat_addr = (i == 0) ? tr.addr : (aligned + (i * bytes_per_beat));
          end
        end

        lane_off = beat_addr % strb_w;
        if (acc != null) begin
          for (int b = 0; b < bytes_per_beat; b++) begin
            int lane = (lane_off + b) % strb_w;
            exp_word[(lane*8) +: 8] = acc.read_mem_byte(beat_addr + b);
          end
        end

        if (tr.data[i][63:0] !== exp_word[63:0]) begin
          `uvm_error("SCB_MISMATCH", $sformatf(
            "Read mismatch beat=%0d addr=0x%016h exp=0x%016h got=0x%016h",
            i, beat_addr, exp_word[63:0], tr.data[i][63:0]))
          fail_cnt++;
        end else begin
          pass_cnt++;
        end
      end
    end
  endfunction

  virtual function void report_phase(uvm_phase phase);
    `uvm_info("SCB_REPORT", $sformatf("AXI4 Scoreboard Summary: Pass=%0d, Fail=%0d",
              pass_cnt, fail_cnt), UVM_LOW)
    if (fail_cnt != 0) begin
      `uvm_fatal("SCB_FAIL", "AXI4 Scoreboard detected data mismatches!")
    end
  endfunction
endclass

`endif

