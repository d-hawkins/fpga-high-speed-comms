`ifndef MDIO_DRIVER_SVH
`define MDIO_DRIVER_SVH

class mdio_driver extends uvm_driver #(mdio_seq_item);
  `uvm_component_utils(mdio_driver)

  mdio_agent_cfg cfg;

  function new(string name = "mdio_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(mdio_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get mdio_agent_cfg in mdio_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    cfg.acc.reset_bus(cfg.mode);

    forever begin
      seq_item_port.get_next_item(req);
      if (cfg.mode == MDIO_MODE_MASTER) begin
        cfg.acc.exec_master_tx(req);
      end else if (cfg.mode == MDIO_MODE_SLAVE) begin
        cfg.acc.exec_slave_rx_tx(req);
      end
      seq_item_port.item_done();
    end
  endtask
endclass

`endif
