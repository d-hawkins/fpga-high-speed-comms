`ifndef AXIL_MONITOR_SVH
`define AXIL_MONITOR_SVH

class axil_monitor extends uvm_monitor;
  `uvm_component_utils(axil_monitor)

  axil_agent_cfg cfg;
  uvm_analysis_port #(axil_seq_item) ap;

  function new(string name = "axil_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axil_agent_cfg in axil_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    axil_seq_item tr;
    forever begin
      cfg.acc.monitor_txn(tr);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
