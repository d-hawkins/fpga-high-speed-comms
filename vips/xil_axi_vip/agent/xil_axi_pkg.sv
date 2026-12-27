`ifndef XIL_AXI_PKG_SV
`define XIL_AXI_PKG_SV

package xil_axi_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import axi_vip_pkg::*;
  import axil_pkg::*;

  `include "xil_axi_agent_cfg.svh"
  `include "xil_axi_driver.svh"
  `include "xil_axi_agent.svh"
endpackage

`endif
