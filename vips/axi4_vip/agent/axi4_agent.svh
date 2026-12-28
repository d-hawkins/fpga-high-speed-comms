`ifndef AXI4_AGENT_SVH
`define AXI4_AGENT_SVH

class axi4_agent extends uvm_agent;
  `uvm_component_utils(axi4_agent)

  axi4_agent_cfg cfg;
  axi4_driver    driver;
  axi4_sequencer sequencer;
  axi4_monitor   monitor;

  uvm_analysis_port #(axi4_seq_item) ap;

  function new(string name = "axi4_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(axi4_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "axi4_agent requires axi4_agent_cfg in uvm_config_db")
    end

    if (cfg.acc == null) begin
      if (!uvm_config_db#(axi4_accessor)::get(this, "", cfg.inst_name, cfg.acc)) begin
        if (!uvm_config_db#(axi4_accessor)::get(this, "", "acc", cfg.acc)) begin
          `uvm_fatal("ACC_ERR", $sformatf("No axi4_accessor found for inst_name='%s'", cfg.inst_name))
        end
      end
    end

    cfg.sync_widths_from_accessor();

    if (cfg.has_monitor) begin
      monitor = axi4_monitor::type_id::create("monitor", this);
      uvm_config_db#(axi4_agent_cfg)::set(this, "monitor", "cfg", cfg);
    end

    if (cfg.mode == AXI4_MODE_MASTER || cfg.mode == AXI4_MODE_SLAVE) begin
      driver = axi4_driver::type_id::create("driver", this);
      uvm_config_db#(axi4_agent_cfg)::set(this, "driver", "cfg", cfg);
    end

    if (cfg.mode == AXI4_MODE_MASTER) begin
      sequencer = axi4_sequencer::type_id::create("sequencer", this);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.has_monitor) begin
      ap = monitor.ap;
    end
    if (cfg.mode == AXI4_MODE_MASTER) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction
endclass

`endif
