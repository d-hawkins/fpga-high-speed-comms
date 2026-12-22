`ifndef GMII_AGENT_SVH
`define GMII_AGENT_SVH

class gmii_agent extends uvm_agent;
  `uvm_component_utils(gmii_agent)

  gmii_agent_cfg cfg;
  gmii_driver    driver;
  gmii_sequencer sequencer;
  gmii_monitor   monitor;

  uvm_analysis_port #(gmii_seq_item) ap;
  uvm_analysis_port #(gmii_seq_item) drv_ap;

  function new(string name = "gmii_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "gmii_agent requires gmii_agent_cfg in uvm_config_db")
    end

    if (cfg.acc == null) begin
      if (!uvm_config_db#(gmii_accessor)::get(this, "", cfg.inst_name, cfg.acc)) begin
        if (!uvm_config_db#(gmii_accessor)::get(this, "", "acc", cfg.acc)) begin
          `uvm_fatal("ACC_ERR", $sformatf("No gmii_accessor found for inst_name='%s'", cfg.inst_name))
        end
      end
    end

    if (cfg.has_monitor) begin
      monitor = gmii_monitor::type_id::create("monitor", this);
      uvm_config_db#(gmii_agent_cfg)::set(this, "monitor", "cfg", cfg);
    end

    if (cfg.mode == GMII_MODE_MASTER) begin
      driver    = gmii_driver::type_id::create("driver", this);
      sequencer = gmii_sequencer::type_id::create("sequencer", this);
      uvm_config_db#(gmii_agent_cfg)::set(this, "driver", "cfg", cfg);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.has_monitor) begin
      ap = monitor.ap;
    end
    if (cfg.mode == GMII_MODE_MASTER) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
      drv_ap = driver.item_sent_ap;
    end
  endfunction
endclass

`endif
