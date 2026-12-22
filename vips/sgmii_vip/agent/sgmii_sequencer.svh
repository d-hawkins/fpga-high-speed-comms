`ifndef SGMII_SEQUENCER_SVH
`define SGMII_SEQUENCER_SVH

class sgmii_sequencer extends uvm_sequencer #(sgmii_seq_item);
  `uvm_component_utils(sgmii_sequencer)

  function new(string name = "sgmii_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

`endif
