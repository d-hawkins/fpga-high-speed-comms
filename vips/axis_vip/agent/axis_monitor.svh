`ifndef AXIS_MONITOR_SVH
`define AXIS_MONITOR_SVH

class axis_monitor extends uvm_monitor;
  `uvm_component_utils(axis_monitor)

  axis_agent_cfg cfg;
  uvm_analysis_port #(axis_seq_item) ap;

  function new(string name = "axis_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axis_agent_cfg in axis_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    axis_seq_item tr;
    forever begin
      cfg.acc.monitor_beat(tr);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
