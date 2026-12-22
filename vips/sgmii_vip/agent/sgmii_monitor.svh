`ifndef SGMII_MONITOR_SVH
`define SGMII_MONITOR_SVH

class sgmii_monitor extends uvm_monitor;
  `uvm_component_utils(sgmii_monitor)

  sgmii_agent_cfg cfg;
  uvm_analysis_port #(sgmii_seq_item) ap;

  function new(string name = "sgmii_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get sgmii_agent_cfg in sgmii_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    sgmii_seq_item tr;
    // Ensure speed config is visible to monitor receiver even in pure MONITOR mode
    cfg.acc.configure_link(cfg.speed, cfg.enable_an, cfg.an_cfg_reg, 1'b0);
    forever begin
      cfg.acc.monitor_frame(tr);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
