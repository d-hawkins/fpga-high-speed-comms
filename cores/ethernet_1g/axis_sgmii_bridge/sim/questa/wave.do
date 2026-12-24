# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (axis_sgmii_bridge)
# Works for both ENABLE_AN=1 (gen_sgmii_an) and ENABLE_AN=0 (gen_sgmii_fixed1g)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clocks, Resets & PHY Lock Status
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clocks, Resets & Lock}
add wave -noupdate -label refclk625_p     /tb_top/refclk625_p
add wave -noupdate -label reset           /tb_top/reset
add wave -noupdate -label clk125_out      /tb_top/clk125_out
add wave -noupdate -label rst125_n_out    /tb_top/rst125_n_out
add wave -noupdate -label mmcm_locked     /tb_top/dut/mmcm_locked_out
add wave -noupdate -label idelay_rdy      /tb_top/dut/idelay_rdy_out
add wave -noupdate -label sgmii_clk_en    /tb_top/dut/sgmii_clk_en

# ----------------------------------------------------------------------------
# SGMII Link Status & Autonegotiation
# ----------------------------------------------------------------------------
add wave -noupdate -divider {SGMII Link Status & AN}
add wave -noupdate -radix hexadecimal -label status_vector /tb_top/status_vector
add wave -noupdate -color Magenta     -label an_interrupt  /tb_top/an_interrupt
add wave -noupdate                    -label gmii_isolate  /tb_top/dut/gmii_isolate

# ----------------------------------------------------------------------------
# Serial 1.25 Gbps SGMII Differential Pairs
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Serial SGMII LVDS}
add wave -noupdate -color Gold -label txp /tb_top/u_sgmii_tx_if/serial_p
add wave -noupdate -color Gold -label txn /tb_top/u_sgmii_tx_if/serial_n
add wave -noupdate -color Cyan -label rxp /tb_top/u_sgmii_rx_if/serial_p
add wave -noupdate -color Cyan -label rxn /tb_top/u_sgmii_rx_if/serial_n

# ----------------------------------------------------------------------------
# Internal GMII Bridge <-> PCS/PMA Interface
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Internal GMII (u_bridge <-> PHY)}
add wave -noupdate -radix hexadecimal -label gmii_txd   /tb_top/dut/gmii_txd
add wave -noupdate                    -label gmii_tx_en /tb_top/dut/gmii_tx_en
add wave -noupdate                    -label gmii_tx_er /tb_top/dut/gmii_tx_er
add wave -noupdate -radix hexadecimal -label gmii_rxd   /tb_top/dut/gmii_rxd
add wave -noupdate                    -label gmii_rx_dv /tb_top/dut/gmii_rx_dv
add wave -noupdate                    -label gmii_rx_er /tb_top/dut/gmii_rx_er

# ----------------------------------------------------------------------------
# Client TX AXI4-Stream (u_s_axis_if -> u_bridge)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Client TX AXI4-Stream}
add wave -noupdate -radix hexadecimal -label s_axis_tdata  /tb_top/u_s_axis_if/tdata
add wave -noupdate                    -label s_axis_tvalid /tb_top/u_s_axis_if/tvalid
add wave -noupdate                    -label s_axis_tready /tb_top/u_s_axis_if/tready
add wave -noupdate                    -label s_axis_tlast  /tb_top/u_s_axis_if/tlast
add wave -noupdate                    -label s_axis_tuser  /tb_top/u_s_axis_if/tuser
add wave -noupdate                    -label tx_state      /tb_top/dut/u_bridge/u_tx/state

# ----------------------------------------------------------------------------
# Client RX AXI4-Stream (u_bridge -> u_m_axis_if)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Client RX AXI4-Stream}
add wave -noupdate -radix hexadecimal -label m_axis_tdata  /tb_top/u_m_axis_if/tdata
add wave -noupdate                    -label m_axis_tvalid /tb_top/u_m_axis_if/tvalid
add wave -noupdate                    -label m_axis_tready /tb_top/u_m_axis_if/tready
add wave -noupdate                    -label m_axis_tlast  /tb_top/u_m_axis_if/tlast
add wave -noupdate                    -label m_axis_tuser  /tb_top/u_m_axis_if/tuser
add wave -noupdate                    -label rx_state      /tb_top/dut/u_bridge/u_rx/rx_state

# ----------------------------------------------------------------------------
# MDIO Management Interface (ENABLE_AN == 1)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {MDIO Management}
add wave -noupdate -label mdc      /tb_top/u_mdio_if/mdc
add wave -noupdate -label mdio_bus /tb_top/u_mdio_if/mdio
add wave -noupdate -label mdio_o   /tb_top/mdio_o
add wave -noupdate -label mdio_t   /tb_top/mdio_t

# ----------------------------------------------------------------------------
# AXI4-Lite Control & DFT Registers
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

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 190
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
WaveRestoreZoom {0 ps} {10 us}
