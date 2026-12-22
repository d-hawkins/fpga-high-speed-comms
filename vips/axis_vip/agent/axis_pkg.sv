`ifndef AXIS_PKG_SV
`define AXIS_PKG_SV

package axis_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "axis_types.svh"
  `include "axis_seq_item.svh"
  `include "axis_accessor.svh"
  `include "axis_agent_cfg.svh"
  `include "axis_sequencer.svh"
  `include "axis_driver.svh"
  `include "axis_monitor.svh"
  `include "axis_agent.svh"
endpackage

`endif
