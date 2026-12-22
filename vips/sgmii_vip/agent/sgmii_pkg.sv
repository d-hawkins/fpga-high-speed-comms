`ifndef SGMII_PKG_SV
`define SGMII_PKG_SV

package sgmii_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "sgmii_types.svh"
  `include "sgmii_8b10b.svh"
  `include "sgmii_seq_item.svh"
  `include "sgmii_accessor.svh"
  `include "sgmii_agent_cfg.svh"
  `include "sgmii_sequencer.svh"
  `include "sgmii_driver.svh"
  `include "sgmii_monitor.svh"
  `include "sgmii_agent.svh"
endpackage

`endif
