`ifndef MDIO_PKG_SV
`define MDIO_PKG_SV

package mdio_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "mdio_types.svh"
  `include "mdio_seq_item.svh"
  `include "mdio_accessor.svh"
  `include "mdio_agent_cfg.svh"
  `include "mdio_sequencer.svh"
  `include "mdio_driver.svh"
  `include "mdio_monitor.svh"
  `include "mdio_agent.svh"
endpackage

`endif
