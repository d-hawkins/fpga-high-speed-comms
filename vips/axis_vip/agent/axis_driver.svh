class axis_driver extends uvm_driver #(axis_seq_item);
  `uvm_component_utils(axis_driver)

  axis_agent_cfg cfg;
  uvm_analysis_port #(axis_seq_item) item_sent_ap;

  function new(string name = "axis_driver", uvm_component parent = null);
    super.new(name, parent);
    item_sent_ap = new("item_sent_ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axis_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axis_agent_cfg in axis_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    if (cfg.mode == AXIS_MODE_MASTER) begin
      cfg.acc.reset_master();
    end else if (cfg.mode == AXIS_MODE_SLAVE) begin
      cfg.acc.reset_slave();
    end

    forever begin
      seq_item_port.get_next_item(req);
      if (cfg.mode == AXIS_MODE_MASTER) begin
        item_sent_ap.write(req); // Broadcast expected beat before driving
        cfg.acc.drive_master_beat(req, cfg.idle_mode);
      end else if (cfg.mode == AXIS_MODE_SLAVE) begin
        cfg.acc.drive_slave_beat(req, cfg.tready_mode, cfg.tready_high_pct);
      end
      seq_item_port.item_done();
    end
  endtask
endclass
