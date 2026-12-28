`timescale 1ns/1ps

module axis_axi4_bridge #(
  parameter bit          ENABLE_MASTER     = 1'b1,
  parameter bit          ENABLE_SLAVE      = 1'b1,
  parameter int          MAX_PAYLOAD_BYTES = 1472,
  parameter int          M_AXI_ADDR_WIDTH  = 64,
  parameter int          M_AXI_DATA_WIDTH  = 64,
  parameter int          M_AXI_ID_WIDTH    = 4,
  parameter logic [63:0] M_ADDR_BASE       = 64'h0000_0000_0000_0000,
  parameter logic [63:0] M_ADDR_SIZE       = 64'h0000_0000_0000_0000,
  parameter int          S_AXI_ADDR_WIDTH  = 64,
  parameter int          S_AXI_DATA_WIDTH  = 64,
  parameter int          S_AXI_ID_WIDTH    = 4,
  parameter logic [63:0] S_ADDR_BASE       = 64'h0000_0000_0000_0000,
  parameter logic [63:0] S_ADDR_SIZE       = 64'h0000_0000_0000_0000
) (
  input  logic                            aclk,
  input  logic                            aresetn,

  // Ethernet Tunnel AXI4-Stream Interface (8-bit, connects to axis_sgmii_bridge)
  input  logic [7:0]                      s_axis_eth_tdata,
  input  logic                            s_axis_eth_tvalid,
  output logic                            s_axis_eth_tready,
  input  logic                            s_axis_eth_tlast,
  input  logic                            s_axis_eth_tuser,

  output logic [7:0]                      m_axis_eth_tdata,
  output logic                            m_axis_eth_tvalid,
  input  logic                            m_axis_eth_tready,
  output logic                            m_axis_eth_tlast,
  output logic                            m_axis_eth_tuser,

  // AXI4 Full Master Interface (Host -> FPGA Memory/Peripherals)
  output logic [M_AXI_ID_WIDTH-1:0]       m_axi_awid,
  output logic [M_AXI_ADDR_WIDTH-1:0]     m_axi_awaddr,
  output logic [7:0]                      m_axi_awlen,
  output logic [2:0]                      m_axi_awsize,
  output logic [1:0]                      m_axi_awburst,
  output logic [3:0]                      m_axi_awcache,
  output logic [2:0]                      m_axi_awprot,
  output logic                            m_axi_awvalid,
  input  logic                            m_axi_awready,

  output logic [M_AXI_DATA_WIDTH-1:0]     m_axi_wdata,
  output logic [(M_AXI_DATA_WIDTH/8)-1:0] m_axi_wstrb,
  output logic                            m_axi_wlast,
  output logic                            m_axi_wvalid,
  input  logic                            m_axi_wready,

  input  logic [M_AXI_ID_WIDTH-1:0]       m_axi_bid,
  input  logic [1:0]                      m_axi_bresp,
  input  logic                            m_axi_bvalid,
  output logic                            m_axi_bready,

  output logic [M_AXI_ID_WIDTH-1:0]       m_axi_arid,
  output logic [M_AXI_ADDR_WIDTH-1:0]     m_axi_araddr,
  output logic [7:0]                      m_axi_arlen,
  output logic [2:0]                      m_axi_arsize,
  output logic [1:0]                      m_axi_arburst,
  output logic [3:0]                      m_axi_arcache,
  output logic [2:0]                      m_axi_arprot,
  output logic                            m_axi_arvalid,
  input  logic                            m_axi_arready,

  input  logic [M_AXI_ID_WIDTH-1:0]       m_axi_rid,
  input  logic [M_AXI_DATA_WIDTH-1:0]     m_axi_rdata,
  input  logic [1:0]                      m_axi_rresp,
  input  logic                            m_axi_rlast,
  input  logic                            m_axi_rvalid,
  output logic                            m_axi_rready,

  // AXI4 Full Slave Interface (FPGA Fabric Master -> Host Memory/Files)
  input  logic [S_AXI_ID_WIDTH-1:0]       s_axi_awid,
  input  logic [S_AXI_ADDR_WIDTH-1:0]     s_axi_awaddr,
  input  logic [7:0]                      s_axi_awlen,
  input  logic [2:0]                      s_axi_awsize,
  input  logic [1:0]                      s_axi_awburst,
  input  logic [3:0]                      s_axi_awcache,
  input  logic [2:0]                      s_axi_awprot,
  input  logic                            s_axi_awvalid,
  output logic                            s_axi_awready,

  input  logic [S_AXI_DATA_WIDTH-1:0]     s_axi_wdata,
  input  logic [(S_AXI_DATA_WIDTH/8)-1:0] s_axi_wstrb,
  input  logic                            s_axi_wlast,
  input  logic                            s_axi_wvalid,
  output logic                            s_axi_wready,

  output logic [S_AXI_ID_WIDTH-1:0]       s_axi_bid,
  output logic [1:0]                      s_axi_bresp,
  output logic                            s_axi_bvalid,
  input  logic                            s_axi_bready,

  input  logic [S_AXI_ID_WIDTH-1:0]       s_axi_arid,
  input  logic [S_AXI_ADDR_WIDTH-1:0]     s_axi_araddr,
  input  logic [7:0]                      s_axi_arlen,
  input  logic [2:0]                      s_axi_arsize,
  input  logic [1:0]                      s_axi_arburst,
  input  logic [3:0]                      s_axi_arcache,
  input  logic [2:0]                      s_axi_arprot,
  input  logic                            s_axi_arvalid,
  output logic                            s_axi_arready,

  output logic [S_AXI_ID_WIDTH-1:0]       s_axi_rid,
  output logic [S_AXI_DATA_WIDTH-1:0]     s_axi_rdata,
  output logic [1:0]                      s_axi_rresp,
  output logic                            s_axi_rlast,
  output logic                            s_axi_rvalid,
  input  logic                            s_axi_rready
);

  logic [7:0]  m_cmd_opcode, m_cmd_tag, m_cmd_attr;
  logic [15:0] m_cmd_byte_len;
  logic [63:0] m_cmd_addr;
  logic        m_cmd_valid, m_cmd_ready;
  logic [7:0]  m_wdata_tdata;
  logic        m_wdata_tvalid, m_wdata_tready, m_wdata_tlast;

  logic [7:0]  s_resp_tag, s_resp_status;
  logic [15:0] s_resp_byte_len;
  logic        s_resp_is_read, s_resp_valid, s_resp_ready;
  logic [7:0]  s_rdata_tdata;
  logic        s_rdata_tvalid, s_rdata_tready, s_rdata_tlast;

  logic [7:0]  s_req_opcode, s_req_tag, s_req_attr;
  logic [15:0] s_req_byte_len;
  logic [63:0] s_req_addr;
  logic        s_req_valid, s_req_ready;
  logic [7:0]  s_wdata_tdata;
  logic        s_wdata_tvalid, s_wdata_tready, s_wdata_tlast;

  logic [7:0]  m_rsp_opcode, m_rsp_tag, m_rsp_attr, m_rsp_status;
  logic [15:0] m_rsp_byte_len;
  logic [63:0] m_rsp_addr;
  logic        m_rsp_valid, m_rsp_ready;
  logic [7:0]  m_rdata_tdata;
  logic        m_rdata_tvalid, m_rdata_tready, m_rdata_tlast;

  axis_tunnel_framer #(
    .ENABLE_MASTER     (ENABLE_MASTER),
    .ENABLE_SLAVE      (ENABLE_SLAVE),
    .MAX_PAYLOAD_BYTES (MAX_PAYLOAD_BYTES)
  ) u_framer (
    .aclk              (aclk),
    .aresetn           (aresetn),
    .s_axis_eth_tdata  (s_axis_eth_tdata),
    .s_axis_eth_tvalid (s_axis_eth_tvalid),
    .s_axis_eth_tready (s_axis_eth_tready),
    .s_axis_eth_tlast  (s_axis_eth_tlast),
    .s_axis_eth_tuser  (s_axis_eth_tuser),
    .m_axis_eth_tdata  (m_axis_eth_tdata),
    .m_axis_eth_tvalid (m_axis_eth_tvalid),
    .m_axis_eth_tready (m_axis_eth_tready),
    .m_axis_eth_tlast  (m_axis_eth_tlast),
    .m_axis_eth_tuser  (m_axis_eth_tuser),
    .m_cmd_opcode      (m_cmd_opcode),
    .m_cmd_tag         (m_cmd_tag),
    .m_cmd_attr        (m_cmd_attr),
    .m_cmd_byte_len    (m_cmd_byte_len),
    .m_cmd_addr        (m_cmd_addr),
    .m_cmd_valid       (m_cmd_valid),
    .m_cmd_ready       (m_cmd_ready),
    .m_wdata_tdata     (m_wdata_tdata),
    .m_wdata_tvalid    (m_wdata_tvalid),
    .m_wdata_tready    (m_wdata_tready),
    .m_wdata_tlast     (m_wdata_tlast),
    .s_resp_tag        (s_resp_tag),
    .s_resp_status     (s_resp_status),
    .s_resp_byte_len   (s_resp_byte_len),
    .s_resp_is_read    (s_resp_is_read),
    .s_resp_valid      (s_resp_valid),
    .s_resp_ready      (s_resp_ready),
    .s_rdata_tdata     (s_rdata_tdata),
    .s_rdata_tvalid    (s_rdata_tvalid),
    .s_rdata_tready    (s_rdata_tready),
    .s_rdata_tlast     (s_rdata_tlast),
    .s_req_opcode      (s_req_opcode),
    .s_req_tag         (s_req_tag),
    .s_req_attr        (s_req_attr),
    .s_req_byte_len    (s_req_byte_len),
    .s_req_addr        (s_req_addr),
    .s_req_valid       (s_req_valid),
    .s_req_ready       (s_req_ready),
    .s_wdata_tdata     (s_wdata_tdata),
    .s_wdata_tvalid    (s_wdata_tvalid),
    .s_wdata_tready    (s_wdata_tready),
    .s_wdata_tlast     (s_wdata_tlast),
    .m_rsp_opcode      (m_rsp_opcode),
    .m_rsp_tag         (m_rsp_tag),
    .m_rsp_attr        (m_rsp_attr),
    .m_rsp_status      (m_rsp_status),
    .m_rsp_byte_len    (m_rsp_byte_len),
    .m_rsp_addr        (m_rsp_addr),
    .m_rsp_valid       (m_rsp_valid),
    .m_rsp_ready       (m_rsp_ready),
    .m_rdata_tdata     (m_rdata_tdata),
    .m_rdata_tvalid    (m_rdata_tvalid),
    .m_rdata_tready    (m_rdata_tready),
    .m_rdata_tlast     (m_rdata_tlast)
  );

  generate
    if (ENABLE_MASTER) begin : gen_master
      axis_axi4_master #(
        .M_AXI_ADDR_WIDTH (M_AXI_ADDR_WIDTH),
        .M_AXI_DATA_WIDTH (M_AXI_DATA_WIDTH),
        .M_AXI_ID_WIDTH   (M_AXI_ID_WIDTH),
        .M_ADDR_BASE      (M_ADDR_BASE),
        .M_ADDR_SIZE      (M_ADDR_SIZE)
      ) u_master (
        .aclk           (aclk),
        .aresetn        (aresetn),
        .s_cmd_opcode   (m_cmd_opcode),
        .s_cmd_tag      (m_cmd_tag),
        .s_cmd_attr     (m_cmd_attr),
        .s_cmd_byte_len (m_cmd_byte_len),
        .s_cmd_addr     (m_cmd_addr),
        .s_cmd_valid    (m_cmd_valid),
        .s_cmd_ready    (m_cmd_ready),
        .s_wdata_tdata  (m_wdata_tdata),
        .s_wdata_tvalid (m_wdata_tvalid),
        .s_wdata_tready (m_wdata_tready),
        .s_wdata_tlast  (m_wdata_tlast),
        .m_resp_tag     (s_resp_tag),
        .m_resp_status  (s_resp_status),
        .m_resp_byte_len(s_resp_byte_len),
        .m_resp_is_read (s_resp_is_read),
        .m_resp_valid   (s_resp_valid),
        .m_resp_ready   (s_resp_ready),
        .m_rdata_tdata  (s_rdata_tdata),
        .m_rdata_tvalid (s_rdata_tvalid),
        .m_rdata_tready (s_rdata_tready),
        .m_rdata_tlast  (s_rdata_tlast),
        .m_axi_awid     (m_axi_awid),
        .m_axi_awaddr   (m_axi_awaddr),
        .m_axi_awlen    (m_axi_awlen),
        .m_axi_awsize   (m_axi_awsize),
        .m_axi_awburst  (m_axi_awburst),
        .m_axi_awcache  (m_axi_awcache),
        .m_axi_awprot   (m_axi_awprot),
        .m_axi_awvalid  (m_axi_awvalid),
        .m_axi_awready  (m_axi_awready),
        .m_axi_wdata    (m_axi_wdata),
        .m_axi_wstrb    (m_axi_wstrb),
        .m_axi_wlast    (m_axi_wlast),
        .m_axi_wvalid   (m_axi_wvalid),
        .m_axi_wready   (m_axi_wready),
        .m_axi_bid      (m_axi_bid),
        .m_axi_bresp    (m_axi_bresp),
        .m_axi_bvalid   (m_axi_bvalid),
        .m_axi_bready   (m_axi_bready),
        .m_axi_arid     (m_axi_arid),
        .m_axi_araddr   (m_axi_araddr),
        .m_axi_arlen    (m_axi_arlen),
        .m_axi_arsize   (m_axi_arsize),
        .m_axi_arburst  (m_axi_arburst),
        .m_axi_arcache  (m_axi_arcache),
        .m_axi_arprot   (m_axi_arprot),
        .m_axi_arvalid  (m_axi_arvalid),
        .m_axi_arready  (m_axi_arready),
        .m_axi_rid      (m_axi_rid),
        .m_axi_rdata    (m_axi_rdata),
        .m_axi_rresp    (m_axi_rresp),
        .m_axi_rlast    (m_axi_rlast),
        .m_axi_rvalid   (m_axi_rvalid),
        .m_axi_rready   (m_axi_rready)
      );
    end else begin : gen_no_master
      assign m_cmd_ready    = 1'b0;
      assign m_wdata_tready = 1'b0;
      assign s_resp_tag     = 8'h00;
      assign s_resp_status  = 8'h00;
      assign s_resp_byte_len= 16'd0;
      assign s_resp_is_read = 1'b0;
      assign s_resp_valid   = 1'b0;
      assign s_rdata_tdata  = 8'h00;
      assign s_rdata_tvalid = 1'b0;
      assign s_rdata_tlast  = 1'b0;
      assign m_axi_awid     = '0;
      assign m_axi_awaddr   = '0;
      assign m_axi_awlen    = '0;
      assign m_axi_awsize   = '0;
      assign m_axi_awburst  = '0;
      assign m_axi_awcache  = '0;
      assign m_axi_awprot   = '0;
      assign m_axi_awvalid  = 1'b0;
      assign m_axi_wdata    = '0;
      assign m_axi_wstrb    = '0;
      assign m_axi_wlast    = 1'b0;
      assign m_axi_wvalid   = 1'b0;
      assign m_axi_bready   = 1'b0;
      assign m_axi_arid     = '0;
      assign m_axi_araddr   = '0;
      assign m_axi_arlen    = '0;
      assign m_axi_arsize   = '0;
      assign m_axi_arburst  = '0;
      assign m_axi_arcache  = '0;
      assign m_axi_arprot   = '0;
      assign m_axi_arvalid  = 1'b0;
      assign m_axi_rready   = 1'b0;
    end

    if (ENABLE_SLAVE) begin : gen_slave
      axis_axi4_slave #(
        .S_AXI_ADDR_WIDTH  (S_AXI_ADDR_WIDTH),
        .S_AXI_DATA_WIDTH  (S_AXI_DATA_WIDTH),
        .S_AXI_ID_WIDTH    (S_AXI_ID_WIDTH),
        .MAX_PAYLOAD_BYTES (MAX_PAYLOAD_BYTES),
        .S_ADDR_BASE       (S_ADDR_BASE),
        .S_ADDR_SIZE       (S_ADDR_SIZE)
      ) u_slave (
        .aclk           (aclk),
        .aresetn        (aresetn),
        .s_axi_awid     (s_axi_awid),
        .s_axi_awaddr   (s_axi_awaddr),
        .s_axi_awlen    (s_axi_awlen),
        .s_axi_awsize   (s_axi_awsize),
        .s_axi_awburst  (s_axi_awburst),
        .s_axi_awcache  (s_axi_awcache),
        .s_axi_awprot   (s_axi_awprot),
        .s_axi_awvalid  (s_axi_awvalid),
        .s_axi_awready  (s_axi_awready),
        .s_axi_wdata    (s_axi_wdata),
        .s_axi_wstrb    (s_axi_wstrb),
        .s_axi_wlast    (s_axi_wlast),
        .s_axi_wvalid   (s_axi_wvalid),
        .s_axi_wready   (s_axi_wready),
        .s_axi_bid      (s_axi_bid),
        .s_axi_bresp    (s_axi_bresp),
        .s_axi_bvalid   (s_axi_bvalid),
        .s_axi_bready   (s_axi_bready),
        .s_axi_arid     (s_axi_arid),
        .s_axi_araddr   (s_axi_araddr),
        .s_axi_arlen    (s_axi_arlen),
        .s_axi_arsize   (s_axi_arsize),
        .s_axi_arburst  (s_axi_arburst),
        .s_axi_arcache  (s_axi_arcache),
        .s_axi_arprot   (s_axi_arprot),
        .s_axi_arvalid  (s_axi_arvalid),
        .s_axi_arready  (s_axi_arready),
        .s_axi_rid      (s_axi_rid),
        .s_axi_rdata    (s_axi_rdata),
        .s_axi_rresp    (s_axi_rresp),
        .s_axi_rlast    (s_axi_rlast),
        .s_axi_rvalid   (s_axi_rvalid),
        .s_axi_rready   (s_axi_rready),
        .m_req_opcode   (s_req_opcode),
        .m_req_tag      (s_req_tag),
        .m_req_attr     (s_req_attr),
        .m_req_byte_len (s_req_byte_len),
        .m_req_addr     (s_req_addr),
        .m_req_valid    (s_req_valid),
        .m_req_ready    (s_req_ready),
        .m_wdata_tdata  (s_wdata_tdata),
        .m_wdata_tvalid (s_wdata_tvalid),
        .m_wdata_tready (s_wdata_tready),
        .m_wdata_tlast  (s_wdata_tlast),
        .s_rsp_opcode   (m_rsp_opcode),
        .s_rsp_tag      (m_rsp_tag),
        .s_rsp_attr     (m_rsp_attr),
        .s_rsp_status   (m_rsp_status),
        .s_rsp_byte_len (m_rsp_byte_len),
        .s_rsp_addr     (m_rsp_addr),
        .s_rsp_valid    (m_rsp_valid),
        .s_rsp_ready    (m_rsp_ready),
        .s_rdata_tdata  (m_rdata_tdata),
        .s_rdata_tvalid (m_rdata_tvalid),
        .s_rdata_tready (m_rdata_tready),
        .s_rdata_tlast  (m_rdata_tlast)
      );
    end else begin : gen_no_slave
      assign s_axi_awready  = 1'b0;
      assign s_axi_wready   = 1'b0;
      assign s_axi_bid      = '0;
      assign s_axi_bresp    = 2'b00;
      assign s_axi_bvalid   = 1'b0;
      assign s_axi_arready  = 1'b0;
      assign s_axi_rid      = '0;
      assign s_axi_rdata    = '0;
      assign s_axi_rresp    = 2'b00;
      assign s_axi_rlast    = 1'b0;
      assign s_axi_rvalid   = 1'b0;
      assign s_req_opcode   = 8'h00;
      assign s_req_tag      = 8'h00;
      assign s_req_attr     = 8'h00;
      assign s_req_byte_len = 16'd0;
      assign s_req_addr     = 64'd0;
      assign s_req_valid    = 1'b0;
      assign s_wdata_tdata  = 8'h00;
      assign s_wdata_tvalid = 1'b0;
      assign s_wdata_tlast  = 1'b0;
      assign m_rsp_ready    = 1'b0;
      assign m_rdata_tready = 1'b0;
    end
  endgenerate

endmodule
