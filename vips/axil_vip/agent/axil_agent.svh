`ifndef AXIL_AGENT_SVH
`define AXIL_AGENT_SVH

class axil_agent extends uvm_agent;
  `uvm_component_utils(axil_agent)

  axil_agent_cfg cfg;
  axil_driver    driver;
  axil_sequencer sequencer;
  axil_monitor   monitor;

  uvm_analysis_port #(axil_seq_item) ap;

  function new(string name = "axil_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "axil_agent requires axil_agent_cfg in uvm_config_db")
    end

    if (cfg.acc == null) begin
      if (!uvm_config_db#(axil_accessor)::get(this, "", cfg.inst_name, cfg.acc)) begin
        if (!uvm_config_db#(axil_accessor)::get(this, "", "acc", cfg.acc)) begin
          `uvm_fatal("ACC_ERR", $sformatf("No axil_accessor found for inst_name='%s'", cfg.inst_name))
        end
      end
    end

    cfg.sync_widths_from_accessor();

    if (cfg.has_monitor) begin
      monitor = axil_monitor::type_id::create("monitor", this);
      uvm_config_db#(axil_agent_cfg)::set(this, "monitor", "cfg", cfg);
    end

    if (cfg.mode == AXIL_MODE_MASTER) begin
      driver    = axil_driver::type_id::create("driver", this);
      sequencer = axil_sequencer::type_id::create("sequencer", this);
      uvm_config_db#(axil_agent_cfg)::set(this, "driver", "cfg", cfg);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.has_monitor) begin
      ap = monitor.ap;
    end
    if (cfg.mode == AXIL_MODE_MASTER) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction
endclass

`endif
