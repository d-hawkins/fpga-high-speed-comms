`ifndef MDIO_SEQUENCER_SVH
`define MDIO_SEQUENCER_SVH

class mdio_sequencer extends uvm_sequencer #(mdio_seq_item);
  `uvm_component_utils(mdio_sequencer)

  function new(string name = "mdio_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

`endif
