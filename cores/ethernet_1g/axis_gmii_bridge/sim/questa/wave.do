# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (axis_gmii_bridge)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clock & Reset}
add wave -noupdate -label clk125       /tb_top/clk125
add wave -noupdate -label rst_n        /tb_top/rst_n
add wave -noupdate -label sgmii_clk_en /tb_top/sgmii_clk_en

# ----------------------------------------------------------------------------
# AXI4-Lite Control
# ----------------------------------------------------------------------------
add wave -noupdate -divider {AXI4-Lite Control}
add wave -noupdate -radix hexadecimal -label awaddr  /tb_top/u_axil_if/awaddr
add wave -noupdate                    -label awvalid /tb_top/u_axil_if/awvalid
add wave -noupdate                    -label awready /tb_top/u_axil_if/awready
add wave -noupdate -radix hexadecimal -label wdata   /tb_top/u_axil_if/wdata
add wave -noupdate                    -label wvalid  /tb_top/u_axil_if/wvalid
add wave -noupdate                    -label bvalid  /tb_top/u_axil_if/bvalid
add wave -noupdate -radix hexadecimal -label araddr  /tb_top/u_axil_if/araddr
add wave -noupdate                    -label arvalid /tb_top/u_axil_if/arvalid
add wave -noupdate -radix hexadecimal -label rdata   /tb_top/u_axil_if/rdata
add wave -noupdate                    -label rvalid  /tb_top/u_axil_if/rvalid

# ----------------------------------------------------------------------------
# S_AXIS TX Input & TX Engine
# ----------------------------------------------------------------------------
add wave -noupdate -divider {S_AXIS TX Input & TX Engine}
add wave -noupdate -radix hexadecimal -label s_axis_tdata  /tb_top/u_s_axis_if/tdata
add wave -noupdate                    -label s_axis_tvalid /tb_top/u_s_axis_if/tvalid
add wave -noupdate                    -label s_axis_tready /tb_top/u_s_axis_if/tready
add wave -noupdate                    -label s_axis_tlast  /tb_top/u_s_axis_if/tlast
add wave -noupdate                    -label tx_state      /tb_top/dut/u_tx/state
add wave -noupdate                    -label fifo_m_tvalid /tb_top/dut/u_tx/fifo_m_tvalid
add wave -noupdate                    -label fifo_m_tready /tb_top/dut/u_tx/fifo_m_tready

# ----------------------------------------------------------------------------
# GMII TX & RX
# ----------------------------------------------------------------------------
add wave -noupdate -divider {GMII TX & RX}
add wave -noupdate -radix hexadecimal -label gmii_txd   /tb_top/u_gmii_tx_if/data
add wave -noupdate                    -label gmii_tx_en /tb_top/u_gmii_tx_if/en
add wave -noupdate -radix hexadecimal -label gmii_rxd   /tb_top/u_gmii_rx_if/data
add wave -noupdate                    -label gmii_rx_dv /tb_top/u_gmii_rx_if/en
add wave -noupdate                    -label gmii_rx_er /tb_top/u_gmii_rx_if/er

# ----------------------------------------------------------------------------
# RX Engine & M_AXIS Output
# ----------------------------------------------------------------------------
add wave -noupdate -divider {RX Engine & M_AXIS Output}
add wave -noupdate                    -label rx_state      /tb_top/dut/u_rx/rx_state
add wave -noupdate -radix unsigned    -label stg_wr_cnt    /tb_top/dut/u_rx/stg_wr_cnt
add wave -noupdate -radix hexadecimal -label rx_crc        /tb_top/dut/u_rx/rx_crc
add wave -noupdate -radix hexadecimal -label m_axis_tdata  /tb_top/u_m_axis_if/tdata
add wave -noupdate                    -label m_axis_tvalid /tb_top/u_m_axis_if/tvalid
add wave -noupdate                    -label m_axis_tready /tb_top/u_m_axis_if/tready
add wave -noupdate                    -label m_axis_tlast  /tb_top/u_m_axis_if/tlast
add wave -noupdate                    -label m_axis_tuser  /tb_top/u_m_axis_if/tuser

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 180
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
WaveRestoreZoom {0 ps} {5 us}
