`ifndef XIL_AXI_AGENT_SVH
`define XIL_AXI_AGENT_SVH

class xil_axi_agent #(
  type VIP_AGENT_T = int
) extends uvm_agent;
  `uvm_component_param_utils(xil_axi_agent #(VIP_AGENT_T))

  xil_axi_agent_cfg #(VIP_AGENT_T)   cfg;
  uvm_sequencer #(axil_seq_item)     sqr;
  xil_axi_driver #(VIP_AGENT_T)      drv;

  // Embedded axil_accessor adapter so all axil_vip register sequences work unchanged
  class xil_axil_accessor_imp extends axil_accessor;
    xil_axi_agent #(VIP_AGENT_T) parent_agent;

    function new(string name = "xil_axil_accessor_imp");
      super.new(name);
    endfunction

    virtual function string get_inst_name();
      return (parent_agent != null) ? parent_agent.get_full_name() : "";
    endfunction

    virtual function int get_addr_width();
      return (parent_agent != null && parent_agent.cfg != null) ? parent_agent.cfg.expected_addr_w : 32;
    endfunction

    virtual function int get_data_width();
      return (parent_agent != null && parent_agent.cfg != null) ? parent_agent.cfg.expected_data_w : 32;
    endfunction

    virtual task drive_txn(axil_seq_item tr);
      if (parent_agent == null || parent_agent.drv == null) begin
        uvm_pkg::uvm_report_fatal("XIL_AXI_ACC", "xil_axi_agent driver not initialized.");
      end
      parent_agent.drv.drive_axil(tr);
    endtask
  endclass

  xil_axil_accessor_imp accessor;

  function new(string name = "xil_axi_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (cfg == null) begin
      if (!uvm_config_db #(xil_axi_agent_cfg #(VIP_AGENT_T))::get(this, "", "cfg", cfg)) begin
        `uvm_fatal("XIL_AXI_CFG", "Failed to retrieve xil_axi_agent_cfg ('cfg') from uvm_config_db.")
      end
    end

    if (cfg.expected_role == XIL_AXI_ROLE_MASTER) begin
      sqr = uvm_sequencer #(axil_seq_item)::type_id::create("sqr", this);
      drv = xil_axi_driver #(VIP_AGENT_T)::type_id::create("drv", this);
      drv.cfg = cfg;
    end

    accessor = new({get_name(), "_accessor"});
    accessor.parent_agent = this;
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.expected_role == XIL_AXI_ROLE_MASTER) begin
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction

  function axil_accessor get_accessor();
    return accessor;
  endfunction
endclass

`endif
