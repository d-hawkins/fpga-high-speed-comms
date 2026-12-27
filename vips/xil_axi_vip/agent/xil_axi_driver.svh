`ifndef XIL_AXI_DRIVER_SVH
`define XIL_AXI_DRIVER_SVH

class xil_axi_driver #(
  type VIP_AGENT_T = int
) extends uvm_driver #(axil_seq_item);
  `uvm_component_param_utils(xil_axi_driver #(VIP_AGENT_T))

  xil_axi_agent_cfg #(VIP_AGENT_T) cfg;

  function new(string name = "xil_axi_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (cfg == null) begin
      if (!uvm_config_db #(xil_axi_agent_cfg #(VIP_AGENT_T))::get(this, "", "cfg", cfg)) begin
        `uvm_fatal("XIL_AXI_CFG", "Failed to retrieve xil_axi_agent_cfg ('cfg') from uvm_config_db.")
      end
    end

    if (cfg.vip_agent == null) begin
      `uvm_fatal("XIL_AXI_CFG", "cfg.vip_agent is null! Instantiate and start the Xilinx axi_vip agent in tb_top before run_phase.")
    end

    // Verify protocol mode (AXI4-Full vs AXI4-Lite) matches tb_top expectation
    if (VIP_AGENT_T::C_AXI_PROTOCOL != cfg.expected_protocol) begin
      `uvm_fatal("XIL_AXI_CFG", $sformatf(
        "Protocol mismatch: expected %0d, but Xilinx axi_vip is configured as %0d (0=AXI4, 1=AXI3, 2=AXI4LITE).",
        cfg.expected_protocol, VIP_AGENT_T::C_AXI_PROTOCOL))
    end

    // Verify address and data widths match
    if (VIP_AGENT_T::C_AXI_ADDR_WIDTH != cfg.expected_addr_w ||
        VIP_AGENT_T::C_AXI_WDATA_WIDTH != cfg.expected_data_w) begin
      `uvm_fatal("XIL_AXI_CFG", $sformatf(
        "Width mismatch: expected ADDR_W=%0d DATA_W=%0d, got ADDR_W=%0d DATA_W=%0d.",
        cfg.expected_addr_w, cfg.expected_data_w,
        VIP_AGENT_T::C_AXI_ADDR_WIDTH, VIP_AGENT_T::C_AXI_WDATA_WIDTH))
    end
  endfunction

  task run_phase(uvm_phase phase);
    axil_seq_item req;

    // Wait for AXI reset (aresetn) to deassert cleanly before driving transactions
    cfg.vip_agent.vif_proxy.wait_areset_deassert();

    forever begin
      seq_item_port.get_next_item(req);
      drive_axil(req);
      seq_item_port.item_done();
    end
  endtask

  virtual task drive_axil(axil_seq_item tr);
    xil_axi_resp_t          xil_resp;
    bit [31:0]              rdata32;
    xil_axi_data_beat [0:0] wdata_beat;
    xil_axi_data_beat [0:0] rdata_beat;
    xil_axi_resp_t    [0:0] rresp_beat;
    xil_axi_user_beat [0:0] ruser_beat;

    if (cfg.expected_role != XIL_AXI_ROLE_MASTER) begin
      `uvm_fatal("XIL_AXI_ROLE", "drive_axil() called when agent role is not XIL_AXI_ROLE_MASTER.")
    end

    if (cfg.expected_protocol == XIL_AXI_PROTOCOL_AXI4LITE) begin
      if (tr.op == AXIL_WRITE) begin
        cfg.vip_agent.AXI4LITE_WRITE_BURST(
          tr.addr[31:0],
          tr.prot,
          tr.data[31:0],
          xil_resp
        );
        tr.resp = axil_resp_e'(xil_resp);
      end else begin
        cfg.vip_agent.AXI4LITE_READ_BURST(
          tr.addr[31:0],
          tr.prot,
          rdata32,
          xil_resp
        );
        tr.data       = '0;
        tr.data[31:0] = rdata32;
        tr.resp       = axil_resp_e'(xil_resp);
      end
    end else if (cfg.expected_protocol == XIL_AXI_PROTOCOL_AXI4) begin
      // Single-beat AXI4-Full transaction (len = 0, size = 4 bytes)
      if (tr.op == AXIL_WRITE) begin
        wdata_beat[0] = tr.data[31:0];
        cfg.vip_agent.AXI4_WRITE_BURST(
          0,                        // id
          tr.addr[31:0],            // addr
          8'd0,                     // len (1 beat)
          XIL_AXI_SIZE_4BYTE,       // size
          XIL_AXI_BURST_TYPE_INCR,  // burst
          XIL_AXI_ALOCK_NOLOCK,     // lock
          4'b0000,                  // cache
          tr.prot,                  // prot
          4'b0000,                  // region
          4'b0000,                  // qos
          0,                        // awuser
          wdata_beat,               // data
          0,                        // wuser
          xil_resp                  // bresp
        );
        tr.resp = axil_resp_e'(xil_resp);
      end else begin
        cfg.vip_agent.AXI4_READ_BURST(
          0,                        // id
          tr.addr[31:0],            // addr
          8'd0,                     // len (1 beat)
          XIL_AXI_SIZE_4BYTE,       // size
          XIL_AXI_BURST_TYPE_INCR,  // burst
          XIL_AXI_ALOCK_NOLOCK,     // lock
          4'b0000,                  // cache
          tr.prot,                  // prot
          4'b0000,                  // region
          4'b0000,                  // qos
          0,                        // aruser
          rdata_beat,               // data
          rresp_beat,               // rresp
          ruser_beat                // ruser
        );
        tr.data       = '0;
        tr.data[31:0] = rdata_beat[0][31:0];
        tr.resp       = axil_resp_e'(rresp_beat[0]);
      end
    end else begin
      `uvm_fatal("XIL_AXI_PROTO", $sformatf("Unsupported protocol %0d in drive_axil().", cfg.expected_protocol))
    end
  endtask
endclass

`endif
