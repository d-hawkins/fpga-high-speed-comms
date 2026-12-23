`ifndef MDIO_AGENT_SVH
`define MDIO_AGENT_SVH

class mdio_agent extends uvm_agent;
  `uvm_component_utils(mdio_agent)

  mdio_agent_cfg cfg;
  mdio_driver    driver;
  mdio_sequencer sequencer;
  mdio_monitor   monitor;

  uvm_analysis_port #(mdio_seq_item) ap;

  function new(string name = "mdio_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(mdio_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "mdio_agent requires mdio_agent_cfg in uvm_config_db")
    end

    if (cfg.acc == null) begin
      if (!uvm_config_db#(mdio_accessor)::get(this, "", cfg.inst_name, cfg.acc)) begin
        if (!uvm_config_db#(mdio_accessor)::get(this, "", "acc", cfg.acc)) begin
          `uvm_fatal("ACC_ERR", $sformatf("No mdio_accessor found for inst_name='%s'", cfg.inst_name))
        end
      end
    end

    // Sync initial PHY address mask from agent config to the concrete accessor
    cfg.acc.set_phy_addr_mask(cfg.phy_addr_mask);

    if (cfg.has_monitor) begin
      monitor = mdio_monitor::type_id::create("monitor", this);
      uvm_config_db#(mdio_agent_cfg)::set(this, "monitor", "cfg", cfg);
    end

    if (cfg.mode inside {MDIO_MODE_MASTER, MDIO_MODE_SLAVE}) begin
      driver    = mdio_driver::type_id::create("driver", this);
      sequencer = mdio_sequencer::type_id::create("sequencer", this);
      uvm_config_db#(mdio_agent_cfg)::set(this, "driver", "cfg", cfg);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.has_monitor) begin
      ap = monitor.ap;
    end
    if (cfg.mode inside {MDIO_MODE_MASTER, MDIO_MODE_SLAVE}) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction
endclass

`endif
