`ifndef GMII_PKG_SV
`define GMII_PKG_SV

package gmii_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "gmii_types.svh"
  `include "gmii_seq_item.svh"
  `include "gmii_accessor.svh"
  `include "gmii_agent_cfg.svh"
  `include "gmii_sequencer.svh"
  `include "gmii_driver.svh"
  `include "gmii_monitor.svh"
  `include "gmii_agent.svh"
endpackage

`endif
