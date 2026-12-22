`ifndef MDIO_MONITOR_SVH
`define MDIO_MONITOR_SVH

class mdio_monitor extends uvm_monitor;
  `uvm_component_utils(mdio_monitor)

  mdio_agent_cfg cfg;
  uvm_analysis_port #(mdio_seq_item) ap;

  function new(string name = "mdio_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(mdio_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get mdio_agent_cfg in mdio_monitor")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    mdio_seq_item tr;
    forever begin
      cfg.acc.monitor_tx(tr);
      if (tr != null) begin
        ap.write(tr);
      end
    end
  endtask
endclass

`endif
