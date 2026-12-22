`ifndef AXIS_SEQUENCER_SVH
`define AXIS_SEQUENCER_SVH

class axis_sequencer extends uvm_sequencer #(axis_seq_item);
  `uvm_component_utils(axis_sequencer)

  function new(string name = "axis_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

`endif
