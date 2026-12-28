`timescale 1ns/1ps

module tb_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axis_pkg::*;
  import axi4_pkg::*;
  import axis_tunnel_pkg::*;
  import axi4_bridge_tb_pkg::*;

  logic aclk    = 1'b0;
  logic aresetn = 1'b0;

  always #4ns aclk = ~aclk; // 125 MHz

  initial begin
    aresetn = 1'b0;
    repeat (10) @(posedge aclk);
    aresetn = 1'b1;
  end

  axis_if #(.INST_NAME("s_axis_eth"), .TDATA_WIDTH(8), .TUSER_WIDTH(1)) s_eth_if (.aclk(aclk), .aresetn(aresetn));
  axis_if #(.INST_NAME("m_axis_eth"), .TDATA_WIDTH(8), .TUSER_WIDTH(1)) m_eth_if (.aclk(aclk), .aresetn(aresetn));

  axi4_if #(.INST_NAME("m_axi_if"), .ADDR_WIDTH(64), .DATA_WIDTH(64), .ID_WIDTH(4)) m_axi_if (.aclk(aclk), .aresetn(aresetn));
  axi4_if #(.INST_NAME("s_axi_if"), .ADDR_WIDTH(64), .DATA_WIDTH(64), .ID_WIDTH(4)) s_axi_if (.aclk(aclk), .aresetn(aresetn));

  // MAX_PAYLOAD_BYTES=64 in TB so 96-byte Slave bursts cleanly test multi-packet splitting
  axis_axi4_bridge #(
    .ENABLE_MASTER     (1'b1),
    .ENABLE_SLAVE      (1'b1),
    .MAX_PAYLOAD_BYTES (64),
    .M_AXI_ADDR_WIDTH  (64),
    .M_AXI_DATA_WIDTH  (64),
    .M_AXI_ID_WIDTH    (4),
    .M_ADDR_BASE       (64'h0000_0000_8000_0000),
    .M_ADDR_SIZE       (64'h0000_0000_1000_0000),
    .S_AXI_ADDR_WIDTH  (64),
    .S_AXI_DATA_WIDTH  (64),
    .S_AXI_ID_WIDTH    (4),
    .S_ADDR_BASE       (64'h0000_0001_0000_0000),
    .S_ADDR_SIZE       (64'h0000_0001_0000_0000)
  ) u_dut (
    .aclk              (aclk),
    .aresetn           (aresetn),
    .s_axis_eth_tdata  (s_eth_if.tdata),
    .s_axis_eth_tvalid (s_eth_if.tvalid),
    .s_axis_eth_tready (s_eth_if.tready),
    .s_axis_eth_tlast  (s_eth_if.tlast),
    .s_axis_eth_tuser  (s_eth_if.tuser),
    .m_axis_eth_tdata  (m_eth_if.tdata),
    .m_axis_eth_tvalid (m_eth_if.tvalid),
    .m_axis_eth_tready (m_eth_if.tready),
    .m_axis_eth_tlast  (m_eth_if.tlast),
    .m_axis_eth_tuser  (m_eth_if.tuser),

    .m_axi_awid        (m_axi_if.awid),
    .m_axi_awaddr      (m_axi_if.awaddr),
    .m_axi_awlen       (m_axi_if.awlen),
    .m_axi_awsize      (m_axi_if.awsize),
    .m_axi_awburst     (m_axi_if.awburst),
    .m_axi_awcache     (m_axi_if.awcache),
    .m_axi_awprot      (m_axi_if.awprot),
    .m_axi_awvalid     (m_axi_if.awvalid),
    .m_axi_awready     (m_axi_if.awready),
    .m_axi_wdata       (m_axi_if.wdata),
    .m_axi_wstrb       (m_axi_if.wstrb),
    .m_axi_wlast       (m_axi_if.wlast),
    .m_axi_wvalid      (m_axi_if.wvalid),
    .m_axi_wready      (m_axi_if.wready),
    .m_axi_bid         (m_axi_if.bid),
    .m_axi_bresp       (m_axi_if.bresp),
    .m_axi_bvalid      (m_axi_if.bvalid),
    .m_axi_bready      (m_axi_if.bready),
    .m_axi_arid        (m_axi_if.arid),
    .m_axi_araddr      (m_axi_if.araddr),
    .m_axi_arlen       (m_axi_if.arlen),
    .m_axi_arsize      (m_axi_if.arsize),
    .m_axi_arburst     (m_axi_if.arburst),
    .m_axi_arcache     (m_axi_if.arcache),
    .m_axi_arprot      (m_axi_if.arprot),
    .m_axi_arvalid     (m_axi_if.arvalid),
    .m_axi_arready     (m_axi_if.arready),
    .m_axi_rid         (m_axi_if.rid),
    .m_axi_rdata       (m_axi_if.rdata),
    .m_axi_rresp       (m_axi_if.rresp),
    .m_axi_rlast       (m_axi_if.rlast),
    .m_axi_rvalid      (m_axi_if.rvalid),
    .m_axi_rready      (m_axi_if.rready),

    .s_axi_awid        (s_axi_if.awid),
    .s_axi_awaddr      (s_axi_if.awaddr),
    .s_axi_awlen       (s_axi_if.awlen),
    .s_axi_awsize      (s_axi_if.awsize),
    .s_axi_awburst     (s_axi_if.awburst),
    .s_axi_awcache     (s_axi_if.awcache),
    .s_axi_awprot      (s_axi_if.awprot),
    .s_axi_awvalid     (s_axi_if.awvalid),
    .s_axi_awready     (s_axi_if.awready),
    .s_axi_wdata       (s_axi_if.wdata),
    .s_axi_wstrb       (s_axi_if.wstrb),
    .s_axi_wlast       (s_axi_if.wlast),
    .s_axi_wvalid      (s_axi_if.wvalid),
    .s_axi_wready      (s_axi_if.wready),
    .s_axi_bid         (s_axi_if.bid),
    .s_axi_bresp       (s_axi_if.bresp),
    .s_axi_bvalid      (s_axi_if.bvalid),
    .s_axi_bready      (s_axi_if.bready),
    .s_axi_arid        (s_axi_if.arid),
    .s_axi_araddr      (s_axi_if.araddr),
    .s_axi_arlen       (s_axi_if.arlen),
    .s_axi_arsize      (s_axi_if.arsize),
    .s_axi_arburst     (s_axi_if.arburst),
    .s_axi_arcache     (s_axi_if.arcache),
    .s_axi_arprot      (s_axi_if.arprot),
    .s_axi_arvalid     (s_axi_if.arvalid),
    .s_axi_arready     (s_axi_if.arready),
    .s_axi_rid         (s_axi_if.rid),
    .s_axi_rdata       (s_axi_if.rdata),
    .s_axi_rresp       (s_axi_if.rresp),
    .s_axi_rlast       (s_axi_if.rlast),
    .s_axi_rvalid      (s_axi_if.rvalid),
    .s_axi_rready      (s_axi_if.rready)
  );

  // Behavioral Host responder for axi4_bridge_slave_test:
  // Captures m_axis_eth requests (WRITE_REQ/READ_REQ) into sparse host_mem and replies on s_axis_eth
  bit [7:0] host_mem [logic [63:0]];
  initial begin
    string testname;
    wait (aresetn === 1'b1);
    if ($value$plusargs("UVM_TESTNAME=%s", testname) && testname == "axi4_bridge_slave_test") begin
      forever begin
        byte unsigned rx_pkt[$];
        byte unsigned op, tag;
        logic [15:0]  blen;
        logic [63:0]  addr;
        byte unsigned tx_pkt[];

        rx_pkt.delete();
        do begin
          @(posedge aclk);
          if (aresetn && m_eth_if.tvalid && m_eth_if.tready) begin
            rx_pkt.push_back(m_eth_if.tdata);
          end
        end while (!(aresetn && m_eth_if.tvalid && m_eth_if.tready && m_eth_if.tlast));

        op   = rx_pkt[0];
        tag  = rx_pkt[1];
        blen = {rx_pkt[5], rx_pkt[4]};
        addr = {rx_pkt[15], rx_pkt[14], rx_pkt[13], rx_pkt[12],
                rx_pkt[11], rx_pkt[10], rx_pkt[9],  rx_pkt[8]};

        if (op == TUNNEL_OP_WRITE_REQ) begin
          for (int i = 0; i < blen; i++) begin
            host_mem[addr + 64'(i)] = rx_pkt[16 + i];
          end
          tx_pkt    = new[16];
          tx_pkt[0] = TUNNEL_OP_WRITE_RESP;
          tx_pkt[1] = tag;
          tx_pkt[2] = 8'h00;
          tx_pkt[3] = TUNNEL_STS_OK;
          for (int i = 4; i < 16; i++) tx_pkt[i] = 8'h00;
        end else begin
          tx_pkt     = new[16 + blen];
          tx_pkt[0]  = TUNNEL_OP_READ_RESP;
          tx_pkt[1]  = tag;
          tx_pkt[2]  = 8'h00;
          tx_pkt[3]  = TUNNEL_STS_OK;
          tx_pkt[4]  = blen[7:0];
          tx_pkt[5]  = blen[15:8];
          for (int i = 6; i < 16; i++) tx_pkt[i] = 8'h00;
          for (int i = 0; i < blen; i++) begin
            tx_pkt[16 + i] = host_mem.exists(addr + 64'(i)) ? host_mem[addr + 64'(i)] : 8'h00;
          end
        end

        for (int i = 0; i < tx_pkt.size(); i++) begin
          automatic axis_seq_item beat = axis_seq_item::type_id::create("host_rsp_beat");
          beat.tdata       = '0;
          beat.tdata[7:0]  = tx_pkt[i];
          beat.tkeep       = '1;
          beat.tstrb       = '1;
          beat.tlast       = (i == tx_pkt.size() - 1);
          beat.tuser       = '0;
          beat.idle_cycles = 0;
          s_eth_if.acc_inst.drive_master_beat(beat, AXIS_IDLE_ZERO);
        end
      end
    end
  end

  initial begin
    run_test();
  end
endmodule
