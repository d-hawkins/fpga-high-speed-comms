`ifndef TUNNEL_FRAMER_SCOREBOARD_SVH
`define TUNNEL_FRAMER_SCOREBOARD_SVH

class tunnel_framer_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(tunnel_framer_scoreboard)

  uvm_analysis_imp #(axis_seq_item, tunnel_framer_scoreboard) eth_rx_imp;

  typedef byte unsigned pkt_bytes_t[];
  pkt_bytes_t   exp_q[$];
  byte unsigned cur_pkt[$];

  int pass_cnt = 0;
  int fail_cnt = 0;

  function new(string name = "tunnel_framer_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    eth_rx_imp = new("eth_rx_imp", this);
  endfunction

  function void expect_eth_pkt(byte unsigned bytes[]);
    exp_q.push_back(bytes);
  endfunction

  virtual function void write(axis_seq_item tr);
    cur_pkt.push_back(tr.tdata[7:0]);
    if (tr.tlast) begin
      pkt_bytes_t exp;
      if (exp_q.size() == 0) begin
        `uvm_error("SCB_UNEXP", $sformatf("Unexpected m_axis_eth packet (%0d bytes)", cur_pkt.size()))
        cur_pkt.delete();
        fail_cnt++;
        return;
      end

      exp = exp_q.pop_front();
      if (cur_pkt.size() != exp.size()) begin
        `uvm_error("SCB_LEN", $sformatf("Length mismatch: exp=%0d got=%0d",
                   exp.size(), cur_pkt.size()))
        cur_pkt.delete();
        fail_cnt++;
        return;
      end

      for (int i = 0; i < exp.size(); i++) begin
        if (cur_pkt[i] !== exp[i]) begin
          `uvm_error("SCB_DATA", $sformatf("Byte[%0d] mismatch: exp=0x%02h got=0x%02h",
                     i, exp[i], cur_pkt[i]))
          cur_pkt.delete();
          fail_cnt++;
          return;
        end
      end

      cur_pkt.delete();
      pass_cnt++;
    end
  endfunction

  task wait_for_expected();
    wait (exp_q.size() == 0);
  endtask

  virtual function void report_phase(uvm_phase phase);
    `uvm_info("SCB_REPORT", $sformatf("Tunnel Framer Scoreboard Summary: Pass=%0d, Fail=%0d, Unmatched=%0d",
              pass_cnt, fail_cnt, exp_q.size()), UVM_LOW)
    if (fail_cnt != 0 || exp_q.size() != 0) begin
      `uvm_fatal("SCB_FAIL", "Tunnel Framer Scoreboard check failed!")
    end
  endfunction
endclass

`endif
