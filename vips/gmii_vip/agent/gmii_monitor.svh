`ifndef GMII_MONITOR_SVH
`define GMII_MONITOR_SVH

class gmii_monitor extends uvm_monitor;
  `uvm_component_utils(gmii_monitor)

  gmii_agent_cfg cfg;
  uvm_analysis_port #(gmii_seq_item) ap;

  function new(string name = "gmii_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get gmii_agent_cfg in gmii_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    gmii_seq_item tr;
    forever begin
      cfg.acc.monitor_frame(tr, cfg.speed);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
