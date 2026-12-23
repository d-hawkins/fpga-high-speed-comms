`ifndef MDIO_ACCESSOR_SVH
`define MDIO_ACCESSOR_SVH

virtual class mdio_accessor extends uvm_object;
  bit [31:0] phy_addr_mask = 32'hFFFF_FFFF;

  function new(string name = "mdio_accessor");
    super.new(name);
  endfunction

  virtual function void set_phy_addr_mask(bit [31:0] mask);
    phy_addr_mask = mask;
  endfunction

  virtual function bit [31:0] get_phy_addr_mask();
    return phy_addr_mask;
  endfunction

  // Transaction-level BFM API
  pure virtual function string get_inst_name();
  pure virtual task reset_bus(mdio_mode_e mode);
  pure virtual task exec_master_tx(mdio_seq_item tr);
  pure virtual task exec_slave_rx_tx(mdio_seq_item tr);
  pure virtual task monitor_tx(output mdio_seq_item tr);
endclass

`endif
