`timescale 1ns/1ps

module axis_gmii_bridge #(
  parameter bit ENABLE_AN      = 1'b0,
  parameter int MAX_FRAG_BYTES = 1496,
  parameter int FIFO_DEPTH     = 2048
) (
  input  logic        clk,
  input  logic        rst_n,

  // AXI4-Lite Control & DFT Statistics Register Interface
  input  logic [7:0]  s_axil_awaddr,
  input  logic        s_axil_awvalid,
  output logic        s_axil_awready,
  input  logic [31:0] s_axil_wdata,
  input  logic [3:0]  s_axil_wstrb,
  input  logic        s_axil_wvalid,
  output logic        s_axil_wready,
  output logic [1:0]  s_axil_bresp,
  output logic        s_axil_bvalid,
  input  logic        s_axil_bready,

  input  logic [7:0]  s_axil_araddr,
  input  logic        s_axil_arvalid,
  output logic        s_axil_arready,
  output logic [31:0] s_axil_rdata,
  output logic [1:0]  s_axil_rresp,
  output logic        s_axil_rvalid,
  input  logic        s_axil_rready,

  // Client AXI4-Stream Slave (TX into Ethernet)
  input  logic [7:0]  s_axis_tdata,
  input  logic        s_axis_tvalid,
  output logic        s_axis_tready,
  input  logic        s_axis_tlast,
  input  logic        s_axis_tuser,

  // Client AXI4-Stream Master (RX from Ethernet)
  output logic [7:0]  m_axis_tdata,
  output logic        m_axis_tvalid,
  input  logic        m_axis_tready,
  output logic        m_axis_tlast,
  output logic        m_axis_tuser,

  // GMII Interface (connects to PG047 or GMII VIP)
  input  logic        sgmii_clk_en,
  output logic [7:0]  gmii_txd,
  output logic        gmii_tx_en,
  output logic        gmii_tx_er,
  input  logic [7:0]  gmii_rxd,
  input  logic        gmii_rx_dv,
  input  logic        gmii_rx_er,

  // Optional SGMII PCS/PMA Link Status Inputs (clk domain)
  input  logic        sts_an_interrupt,
  input  logic [15:0] sts_status_vector
);

  logic        ctrl_tx_en;
  logic        ctrl_rx_en;
  logic        ctrl_flow_en;
  logic        ctrl_promiscuous;
  logic        ctrl_pass_bad_frames;
  logic        ctrl_soft_rst;
  logic [47:0] cfg_local_mac;
  logic [47:0] cfg_remote_mac;
  logic [15:0] cfg_xoff_high_wm;
  logic [15:0] cfg_xon_low_wm;
  logic [31:0] cfg_xoff_timeout;

  logic        sts_tx_paused;
  logic        sts_rx_xoff_sent;
  logic        sts_tx_fifo_full;
  logic        sts_tx_fifo_empty;
  logic        sts_rx_fifo_full;
  logic        sts_rx_fifo_empty;

  logic        inc_tx_pkt;
  logic        inc_rx_pkt;
  logic        inc_drop_crc;
  logic        inc_drop_mac;
  logic        inc_drop_type;
  logic        inc_seq_err;
  logic        inc_flow_rx;
  logic        inc_flow_tx;

  logic        req_send_xoff;
  logic        req_send_xon;
  logic        ack_flow_ctrl;
  logic        core_rst_n;

  assign core_rst_n = rst_n & ~ctrl_soft_rst;

  axis_gmii_bridge_regs #(
    .ENABLE_AN  (ENABLE_AN),
    .FIFO_DEPTH (FIFO_DEPTH)
  ) u_regs (
    .clk                  (clk),
    .rst_n                (rst_n),
    .s_axil_awaddr        (s_axil_awaddr),
    .s_axil_awvalid       (s_axil_awvalid),
    .s_axil_awready       (s_axil_awready),
    .s_axil_wdata         (s_axil_wdata),
    .s_axil_wstrb         (s_axil_wstrb),
    .s_axil_wvalid        (s_axil_wvalid),
    .s_axil_wready        (s_axil_wready),
    .s_axil_bresp         (s_axil_bresp),
    .s_axil_bvalid        (s_axil_bvalid),
    .s_axil_bready        (s_axil_bready),
    .s_axil_araddr        (s_axil_araddr),
    .s_axil_arvalid       (s_axil_arvalid),
    .s_axil_arready       (s_axil_arready),
    .s_axil_rdata         (s_axil_rdata),
    .s_axil_rresp         (s_axil_rresp),
    .s_axil_rvalid        (s_axil_rvalid),
    .s_axil_rready        (s_axil_rready),
    .ctrl_tx_en           (ctrl_tx_en),
    .ctrl_rx_en           (ctrl_rx_en),
    .ctrl_flow_en         (ctrl_flow_en),
    .ctrl_promiscuous     (ctrl_promiscuous),
    .ctrl_pass_bad_frames (ctrl_pass_bad_frames),
    .ctrl_soft_rst        (ctrl_soft_rst),
    .cfg_local_mac        (cfg_local_mac),
    .cfg_remote_mac       (cfg_remote_mac),
    .cfg_xoff_high_wm     (cfg_xoff_high_wm),
    .cfg_xon_low_wm       (cfg_xon_low_wm),
    .cfg_xoff_timeout     (cfg_xoff_timeout),
    .sts_tx_paused        (sts_tx_paused),
    .sts_rx_xoff_sent     (sts_rx_xoff_sent),
    .sts_tx_fifo_full     (sts_tx_fifo_full),
    .sts_tx_fifo_empty    (sts_tx_fifo_empty),
    .sts_rx_fifo_full     (sts_rx_fifo_full),
    .sts_rx_fifo_empty    (sts_rx_fifo_empty),
    .sts_an_interrupt     (sts_an_interrupt),
    .sts_status_vector    (sts_status_vector),
    .inc_tx_pkt           (inc_tx_pkt),
    .inc_rx_pkt           (inc_rx_pkt),
    .inc_drop_crc         (inc_drop_crc),
    .inc_drop_mac         (inc_drop_mac),
    .inc_drop_type        (inc_drop_type),
    .inc_seq_err          (inc_seq_err),
    .inc_flow_rx          (inc_flow_rx),
    .inc_flow_tx          (inc_flow_tx)
  );

  axis_to_gmii_tx #(
    .MAX_FRAG_BYTES (MAX_FRAG_BYTES),
    .FIFO_DEPTH     (FIFO_DEPTH)
  ) u_tx (
    .clk               (clk),
    .rst_n             (core_rst_n),
    .s_axis_tdata      (s_axis_tdata),
    .s_axis_tvalid     (s_axis_tvalid),
    .s_axis_tready     (s_axis_tready),
    .s_axis_tlast      (s_axis_tlast),
    .s_axis_tuser      (s_axis_tuser),
    .sgmii_clk_en      (sgmii_clk_en),
    .gmii_txd          (gmii_txd),
    .gmii_tx_en        (gmii_tx_en),
    .gmii_tx_er        (gmii_tx_er),
    .ctrl_tx_en        (ctrl_tx_en),
    .cfg_local_mac     (cfg_local_mac),
    .cfg_remote_mac    (cfg_remote_mac),
    .tx_paused         (sts_tx_paused),
    .req_send_xoff     (req_send_xoff),
    .req_send_xon      (req_send_xon),
    .ack_flow_ctrl     (ack_flow_ctrl),
    .sts_tx_fifo_full  (sts_tx_fifo_full),
    .sts_tx_fifo_empty (sts_tx_fifo_empty),
    .inc_tx_pkt        (inc_tx_pkt),
    .inc_flow_tx       (inc_flow_tx)
  );

  gmii_to_axis_rx #(
    .MAX_FRAG_BYTES (MAX_FRAG_BYTES),
    .FIFO_DEPTH     (FIFO_DEPTH)
  ) u_rx (
    .clk                  (clk),
    .rst_n                (core_rst_n),
    .sgmii_clk_en         (sgmii_clk_en),
    .gmii_rxd             (gmii_rxd),
    .gmii_rx_dv           (gmii_rx_dv),
    .gmii_rx_er           (gmii_rx_er),
    .m_axis_tdata         (m_axis_tdata),
    .m_axis_tvalid        (m_axis_tvalid),
    .m_axis_tready        (m_axis_tready),
    .m_axis_tlast         (m_axis_tlast),
    .m_axis_tuser         (m_axis_tuser),
    .ctrl_rx_en           (ctrl_rx_en),
    .ctrl_flow_en         (ctrl_flow_en),
    .ctrl_promiscuous     (ctrl_promiscuous),
    .ctrl_pass_bad_frames (ctrl_pass_bad_frames),
    .cfg_local_mac        (cfg_local_mac),
    .cfg_xoff_high_wm     (cfg_xoff_high_wm),
    .cfg_xon_low_wm       (cfg_xon_low_wm),
    .cfg_xoff_timeout     (cfg_xoff_timeout),
    .tx_paused            (sts_tx_paused),
    .sts_rx_xoff_sent     (sts_rx_xoff_sent),
    .req_send_xoff        (req_send_xoff),
    .req_send_xon         (req_send_xon),
    .ack_flow_ctrl        (ack_flow_ctrl),
    .sts_rx_fifo_full     (sts_rx_fifo_full),
    .sts_rx_fifo_empty    (sts_rx_fifo_empty),
    .inc_rx_pkt           (inc_rx_pkt),
    .inc_drop_crc         (inc_drop_crc),
    .inc_drop_mac         (inc_drop_mac),
    .inc_drop_type        (inc_drop_type),
    .inc_seq_err          (inc_seq_err),
    .inc_flow_rx          (inc_flow_rx)
  );

endmodule
