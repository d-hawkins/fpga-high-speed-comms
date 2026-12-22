`ifndef SGMII_AGENT_SVH
`define SGMII_AGENT_SVH

class sgmii_agent extends uvm_agent;
  `uvm_component_utils(sgmii_agent)

  sgmii_agent_cfg cfg;
  sgmii_driver    driver;
  sgmii_sequencer sequencer;
  sgmii_monitor   monitor;

  uvm_analysis_port #(sgmii_seq_item) ap;
  uvm_analysis_port #(sgmii_seq_item) drv_ap;

  function new(string name = "sgmii_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "sgmii_agent requires sgmii_agent_cfg in uvm_config_db")
    end

    if (cfg.acc == null) begin
      if (!uvm_config_db#(sgmii_accessor)::get(this, "", cfg.inst_name, cfg.acc)) begin
        if (!uvm_config_db#(sgmii_accessor)::get(this, "", "acc", cfg.acc)) begin
          `uvm_fatal("ACC_ERR", $sformatf("No sgmii_accessor found for inst_name='%s'", cfg.inst_name))
        end
      end
    end

    if (cfg.has_monitor) begin
      monitor = sgmii_monitor::type_id::create("monitor", this);
      uvm_config_db#(sgmii_agent_cfg)::set(this, "monitor", "cfg", cfg);
    end

    if (cfg.mode == SGMII_MODE_MASTER) begin
      driver    = sgmii_driver::type_id::create("driver", this);
      sequencer = sgmii_sequencer::type_id::create("sequencer", this);
      uvm_config_db#(sgmii_agent_cfg)::set(this, "driver", "cfg", cfg);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.has_monitor) begin
      ap = monitor.ap;
    end
    if (cfg.mode == SGMII_MODE_MASTER) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
      drv_ap = driver.item_sent_ap;
    end
  endfunction
endclass

`endif
