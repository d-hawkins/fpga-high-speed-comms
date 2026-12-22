`ifndef SGMII_ACCESSOR_SVH
`define SGMII_ACCESSOR_SVH

virtual class sgmii_accessor extends uvm_object;
  function new(string name = "sgmii_accessor");
    super.new(name);
  endfunction

  pure virtual function string get_inst_name();
  pure virtual task configure_link(sgmii_speed_e speed, bit enable_an, logic [15:0] an_cfg_reg, bit is_master = 1'b1);
  pure virtual function void set_an_hold(bit hold);
  pure virtual task restart_an();
  pure virtual task wait_link_up();
  pure virtual task send_frame(sgmii_seq_item tr);
  pure virtual task monitor_frame(output sgmii_seq_item tr);
endclass

`endif
