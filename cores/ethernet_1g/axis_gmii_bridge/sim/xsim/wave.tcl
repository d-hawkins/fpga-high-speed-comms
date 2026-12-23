# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (axis_gmii_bridge)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add_wave_divider "Clock & Reset"
add_wave /tb_top/clk125
add_wave /tb_top/rst_n
add_wave /tb_top/sgmii_clk_en

# ----------------------------------------------------------------------------
# AXI4-Lite Control
# ----------------------------------------------------------------------------
add_wave_divider "AXI4-Lite Control"
add_wave -radix hex /tb_top/u_axil_if/awaddr
add_wave            /tb_top/u_axil_if/awvalid
add_wave            /tb_top/u_axil_if/awready
add_wave -radix hex /tb_top/u_axil_if/wdata
add_wave            /tb_top/u_axil_if/wvalid
add_wave            /tb_top/u_axil_if/bvalid
add_wave -radix hex /tb_top/u_axil_if/araddr
add_wave            /tb_top/u_axil_if/arvalid
add_wave -radix hex /tb_top/u_axil_if/rdata
add_wave            /tb_top/u_axil_if/rvalid

# ----------------------------------------------------------------------------
# S_AXIS TX Input & TX Engine
# ----------------------------------------------------------------------------
add_wave_divider "S_AXIS TX Input & TX Engine"
add_wave -radix hex /tb_top/u_s_axis_if/tdata
add_wave            /tb_top/u_s_axis_if/tvalid
add_wave            /tb_top/u_s_axis_if/tready
add_wave            /tb_top/u_s_axis_if/tlast
add_wave            /tb_top/dut/u_tx/state
add_wave            /tb_top/dut/u_tx/fifo_m_tvalid
add_wave            /tb_top/dut/u_tx/fifo_m_tready

# ----------------------------------------------------------------------------
# GMII TX & RX
# ----------------------------------------------------------------------------
add_wave_divider "GMII TX & RX"
add_wave -radix hex /tb_top/u_gmii_tx_if/data
add_wave            /tb_top/u_gmii_tx_if/en
add_wave -radix hex /tb_top/u_gmii_rx_if/data
add_wave            /tb_top/u_gmii_rx_if/en
add_wave            /tb_top/u_gmii_rx_if/er

# ----------------------------------------------------------------------------
# RX Engine & M_AXIS Output
# ----------------------------------------------------------------------------
add_wave_divider "RX Engine & M_AXIS Output"
add_wave            /tb_top/dut/u_rx/rx_state
add_wave -radix dec /tb_top/dut/u_rx/stg_wr_cnt
add_wave -radix hex /tb_top/dut/u_rx/rx_crc
add_wave -radix hex /tb_top/u_m_axis_if/tdata
add_wave            /tb_top/u_m_axis_if/tvalid
add_wave            /tb_top/u_m_axis_if/tready
add_wave            /tb_top/u_m_axis_if/tlast
add_wave            /tb_top/u_m_axis_if/tuser
