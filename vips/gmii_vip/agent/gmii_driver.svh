`ifndef GMII_DRIVER_SVH
`define GMII_DRIVER_SVH

class gmii_driver extends uvm_driver #(gmii_seq_item);
  `uvm_component_utils(gmii_driver)

  gmii_agent_cfg cfg;
  uvm_analysis_port #(gmii_seq_item) item_sent_ap;

  function new(string name = "gmii_driver", uvm_component parent = null);
    super.new(name, parent);
    item_sent_ap = new("item_sent_ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(gmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get gmii_agent_cfg in gmii_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    if (cfg.mode == GMII_MODE_MASTER) begin
      cfg.acc.reset_bus();
    end

    forever begin
      seq_item_port.get_next_item(req);
      if (cfg.mode == GMII_MODE_MASTER) begin
        req.fcs = gmii_seq_item::calc_eth_crc32(req.payload);
        if (req.inject_crc_err) req.fcs ^= 32'h0000_00FF;
        item_sent_ap.write(req);
        cfg.acc.send_frame(req, cfg.speed);
      end
      seq_item_port.item_done();
    end
  endtask
endclass

`endif
