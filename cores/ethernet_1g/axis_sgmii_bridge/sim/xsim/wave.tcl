# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (axis_sgmii_bridge)
# Works for both ENABLE_AN=1 (gen_sgmii_an) and ENABLE_AN=0 (gen_sgmii_fixed1g)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clocks, Resets & PHY Lock Status
# ----------------------------------------------------------------------------
add_wave_divider "Clocks, Resets & Lock"
add_wave /tb_top/refclk625_p
add_wave /tb_top/reset
add_wave /tb_top/clk125_out
add_wave /tb_top/rst125_n_out
add_wave /tb_top/dut/mmcm_locked_out
add_wave /tb_top/dut/idelay_rdy_out
add_wave /tb_top/dut/sgmii_clk_en

# ----------------------------------------------------------------------------
# SGMII Link Status & Autonegotiation
# ----------------------------------------------------------------------------
add_wave_divider "SGMII Link Status & AN"
add_wave -radix hex     /tb_top/status_vector
add_wave -color Magenta /tb_top/an_interrupt
add_wave                /tb_top/dut/gmii_isolate

# ----------------------------------------------------------------------------
# Serial 1.25 Gbps SGMII Differential Pairs
# ----------------------------------------------------------------------------
add_wave_divider "Serial SGMII LVDS"
add_wave -color Gold /tb_top/u_sgmii_tx_if/serial_p
add_wave -color Gold /tb_top/u_sgmii_tx_if/serial_n
add_wave -color Cyan /tb_top/u_sgmii_rx_if/serial_p
add_wave -color Cyan /tb_top/u_sgmii_rx_if/serial_n

# ----------------------------------------------------------------------------
# Internal GMII Bridge <-> PCS/PMA Interface
# ----------------------------------------------------------------------------
add_wave_divider "Internal GMII (u_bridge <-> PHY)"
add_wave -radix hex /tb_top/dut/gmii_txd
add_wave            /tb_top/dut/gmii_tx_en
add_wave            /tb_top/dut/gmii_tx_er
add_wave -radix hex /tb_top/dut/gmii_rxd
add_wave            /tb_top/dut/gmii_rx_dv
add_wave            /tb_top/dut/gmii_rx_er

# ----------------------------------------------------------------------------
# Client TX AXI4-Stream (u_s_axis_if -> u_bridge)
# ----------------------------------------------------------------------------
add_wave_divider "Client TX AXI4-Stream"
add_wave -radix hex /tb_top/u_s_axis_if/tdata
add_wave            /tb_top/u_s_axis_if/tvalid
add_wave            /tb_top/u_s_axis_if/tready
add_wave            /tb_top/u_s_axis_if/tlast
add_wave            /tb_top/u_s_axis_if/tuser
add_wave            /tb_top/dut/u_bridge/u_tx/state

# ----------------------------------------------------------------------------
# Client RX AXI4-Stream (u_bridge -> u_m_axis_if)
# ----------------------------------------------------------------------------
add_wave_divider "Client RX AXI4-Stream"
add_wave -radix hex /tb_top/u_m_axis_if/tdata
add_wave            /tb_top/u_m_axis_if/tvalid
add_wave            /tb_top/u_m_axis_if/tready
add_wave            /tb_top/u_m_axis_if/tlast
add_wave            /tb_top/u_m_axis_if/tuser
add_wave            /tb_top/dut/u_bridge/u_rx/rx_state

# ----------------------------------------------------------------------------
# MDIO Management Interface (ENABLE_AN == 1)
# ----------------------------------------------------------------------------
add_wave_divider "MDIO Management"
add_wave /tb_top/u_mdio_if/mdc
add_wave /tb_top/u_mdio_if/mdio
add_wave /tb_top/mdio_o
add_wave /tb_top/mdio_t

# ----------------------------------------------------------------------------
# AXI4-Lite Control & DFT Registers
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
