`ifndef AXI4_PKG_SV
`define AXI4_PKG_SV

package axi4_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "axi4_types.svh"
  `include "axi4_seq_item.svh"
  `include "axi4_accessor.svh"
  `include "axi4_agent_cfg.svh"
  `include "axi4_sequencer.svh"
  `include "axi4_driver.svh"
  `include "axi4_monitor.svh"
  `include "axi4_agent.svh"
endpackage

`endif
