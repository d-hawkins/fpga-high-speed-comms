`ifndef AXIL_SCOREBOARD_SVH
`define AXIL_SCOREBOARD_SVH

class axil_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axil_scoreboard)

  uvm_analysis_imp #(axil_seq_item, axil_scoreboard) item_export;

  logic [31:0] ref_mem [0:15];
  int unsigned txn_pass = 0;
  int unsigned txn_fail = 0;

  function new(string name = "axil_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    item_export = new("item_export", this);
    for (int i = 0; i < 16; i++) ref_mem[i] = 32'h0;
  endfunction

  virtual function void write(axil_seq_item tr);
    bit in_range = (tr.addr[31:0] < 32'h0000_0040);
    axil_resp_e exp_resp = in_range ? AXIL_RESP_OKAY : AXIL_RESP_DECERR;

    if (tr.resp !== exp_resp) begin
      `uvm_error("SCB_RESP", $sformatf("Response mismatch on %s: EXP=%s ACT=%s",
                 tr.convert2string(), exp_resp.name(), tr.resp.name()))
      txn_fail++;
      return;
    end

    if (tr.op == AXIL_WRITE) begin
      if (in_range) begin
        for (int b = 0; b < 4; b++) begin
          if (tr.wstrb[b]) ref_mem[tr.addr[5:2]][b*8 +: 8] = tr.data[b*8 +: 8];
        end
      end
      txn_pass++;
    end else begin
      logic [31:0] exp_data = in_range ? ref_mem[tr.addr[5:2]] : 32'hDEAD_BEEF;
      if (tr.data[31:0] !== exp_data) begin
        `uvm_error("SCB_DATA", $sformatf("Read data mismatch at 0x%08h: EXP=0x%08h ACT=0x%08h",
                   tr.addr[31:0], exp_data, tr.data[31:0]))
        txn_fail++;
      end else begin
        txn_pass++;
      end
    end
  endfunction

  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB_REPORT", $sformatf("AXIL Scoreboard Summary: Pass=%0d, Fail=%0d", txn_pass, txn_fail), UVM_LOW)
    if (txn_fail > 0 || txn_pass == 0) begin
      `uvm_error("SCB_REPORT", "AXIL VIP Verification FAILED!")
    end
  endfunction
endclass

`endif
