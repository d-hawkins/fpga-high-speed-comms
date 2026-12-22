`ifndef SGMII_DRIVER_SVH
`define SGMII_DRIVER_SVH

class sgmii_driver extends uvm_driver #(sgmii_seq_item);
  `uvm_component_utils(sgmii_driver)

  sgmii_agent_cfg cfg;
  uvm_analysis_port #(sgmii_seq_item) item_sent_ap;

  function new(string name = "sgmii_driver", uvm_component parent = null);
    super.new(name, parent);
    item_sent_ap = new("item_sent_ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(sgmii_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get sgmii_agent_cfg in sgmii_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    if (cfg.mode == SGMII_MODE_MASTER) begin
      cfg.update_an_reg_for_speed();
      cfg.acc.configure_link(cfg.speed, cfg.enable_an, cfg.an_cfg_reg);
      cfg.acc.wait_link_up();
    end

    forever begin
      seq_item_port.get_next_item(req);
      if (cfg.mode == SGMII_MODE_MASTER) begin
        req.fcs = sgmii_seq_item::calc_eth_crc32(req.payload);
        if (req.inject_crc_err) req.fcs ^= 32'h0000_00FF;
        item_sent_ap.write(req);
        cfg.acc.send_frame(req);
      end
      seq_item_port.item_done();
    end
  endtask
endclass

`endif
