`ifndef AXI4_MONITOR_SVH
`define AXI4_MONITOR_SVH

class axi4_monitor extends uvm_monitor;
  `uvm_component_utils(axi4_monitor)

  axi4_agent_cfg cfg;
  uvm_analysis_port #(axi4_seq_item) ap;

  function new(string name = "axi4_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axi4_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axi4_agent_cfg in axi4_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    axi4_seq_item tr;
    forever begin
      cfg.acc.monitor_txn(tr);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
