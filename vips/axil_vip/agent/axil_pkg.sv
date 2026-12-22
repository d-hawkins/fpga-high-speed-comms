`ifndef AXIL_PKG_SV
`define AXIL_PKG_SV

package axil_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "axil_types.svh"
  `include "axil_seq_item.svh"
  `include "axil_accessor.svh"
  `include "axil_agent_cfg.svh"
  `include "axil_sequencer.svh"
  `include "axil_driver.svh"
  `include "axil_monitor.svh"
  `include "axil_agent.svh"
endpackage

`endif

