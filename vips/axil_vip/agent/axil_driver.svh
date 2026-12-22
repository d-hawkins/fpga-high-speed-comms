`ifndef AXIL_DRIVER_SVH
`define AXIL_DRIVER_SVH

class axil_driver extends uvm_driver #(axil_seq_item);
  `uvm_component_utils(axil_driver)

  axil_agent_cfg cfg;

  function new(string name = "axil_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axil_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axil_agent_cfg in axil_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    cfg.acc.reset_master();

    forever begin
      seq_item_port.get_next_item(req);
      if (cfg.mode == AXIL_MODE_MASTER) begin
        cfg.acc.drive_txn(req);
      end
      seq_item_port.item_done();
    end
  endtask
endclass

`endif
