`ifndef XIL_AXI_AGENT_CFG_SVH
`define XIL_AXI_AGENT_CFG_SVH

typedef enum int {
  XIL_AXI_ROLE_MASTER      = 0,
  XIL_AXI_ROLE_SLAVE       = 1,
  XIL_AXI_ROLE_PASSTHROUGH = 2
} xil_axi_role_e;

// Matches Xilinx axi_vip C_AXI_PROTOCOL parameter encoding
typedef enum int {
  XIL_AXI_PROTOCOL_AXI4     = 0,
  XIL_AXI_PROTOCOL_AXI3     = 1,
  XIL_AXI_PROTOCOL_AXI4LITE = 2
} xil_axi_protocol_e;

class xil_axi_agent_cfg #(
  type VIP_AGENT_T = int
) extends uvm_object;
  `uvm_object_param_utils(xil_axi_agent_cfg #(VIP_AGENT_T))

  // Handle to the instantiated Xilinx axi_vip agent (created in tb_top)
  VIP_AGENT_T        vip_agent;

  // Expected configuration checked against VIP_AGENT_T parameters in build_phase
  xil_axi_role_e     expected_role     = XIL_AXI_ROLE_MASTER;
  xil_axi_protocol_e expected_protocol = XIL_AXI_PROTOCOL_AXI4LITE;
  int unsigned       expected_addr_w   = 32;
  int unsigned       expected_data_w   = 32;

  function new(string name = "xil_axi_agent_cfg");
    super.new(name);
  endfunction
endclass

`endif
