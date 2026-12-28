`ifndef AXI4_DRIVER_SVH
`define AXI4_DRIVER_SVH

class axi4_driver extends uvm_driver #(axi4_seq_item);
  `uvm_component_utils(axi4_driver)

  axi4_agent_cfg cfg;

  function new(string name = "axi4_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axi4_agent_cfg)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("CFG_ERR", "Failed to get axi4_agent_cfg in axi4_driver")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    if (cfg.mode == AXI4_MODE_MASTER) begin
      cfg.acc.reset_master();
      forever begin
        seq_item_port.get_next_item(req);
        cfg.acc.drive_txn(req);
        seq_item_port.item_done();
      end
    end else if (cfg.mode == AXI4_MODE_SLAVE) begin
      cfg.acc.reset_slave();
      cfg.acc.run_slave(
        cfg.slave_err_en,
        cfg.slave_err_base,
        cfg.slave_err_mask,
        cfg.slave_err_resp,
        cfg.slave_resp_lat
      );
    end
  endtask
endclass

`endif
