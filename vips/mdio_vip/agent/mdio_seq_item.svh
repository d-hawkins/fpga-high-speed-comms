`ifndef MDIO_SEQ_ITEM_SVH
`define MDIO_SEQ_ITEM_SVH

class mdio_seq_item extends uvm_sequence_item;
  rand mdio_clause_e clause;
  rand mdio_op_e     op;
  rand logic [4:0]   phy_addr;          // PRTAD in Clause 45
  rand logic [4:0]   reg_dev_addr;      // REGAD in Clause 22, DEVAD in Clause 45
  rand logic [15:0]  data;              // Write data, Read data, or C45 Address
  rand int unsigned  preamble_len = 32; // Default 32 bits

  `uvm_object_utils_begin(mdio_seq_item)
    `uvm_field_enum(mdio_clause_e, clause, UVM_ALL_ON)
    `uvm_field_enum(mdio_op_e, op, UVM_ALL_ON)
    `uvm_field_int(phy_addr, UVM_ALL_ON)
    `uvm_field_int(reg_dev_addr, UVM_ALL_ON)
    `uvm_field_int(data, UVM_ALL_ON)
    `uvm_field_int(preamble_len, UVM_ALL_ON)
  `uvm_object_utils_end

  constraint c_default_preamble {
    soft preamble_len == 32;
  }

  constraint c_valid_c22_op {
    if (clause == MDIO_CLAUSE_22) {
      op inside {MDIO_WRITE, MDIO_READ};
    }
  }

  function new(string name = "mdio_seq_item");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("[%s] OP=%s PHY/PRT=0x%02h REG/DEV=0x%02h DATA=0x%04h",
                     clause.name(), op.name(), phy_addr, reg_dev_addr, data);
  endfunction
endclass

`endif
