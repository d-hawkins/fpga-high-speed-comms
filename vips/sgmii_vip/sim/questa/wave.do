# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (sgmii_vip)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# 625 MHz LVDS Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {625 MHz LVDS Clock & Reset}
add wave -noupdate -label clk625_p /tb_top/u_sgmii_if/clk625_p
add wave -noupdate -label clk625_n /tb_top/u_sgmii_if/clk625_n
add wave -noupdate -label rst_n    /tb_top/u_sgmii_if/rst_n

# ----------------------------------------------------------------------------
# SGMII Serial Lane
# ----------------------------------------------------------------------------
add wave -noupdate -divider {SGMII Serial Lane}
add wave -noupdate -color Gold -label serial_p /tb_top/u_sgmii_if/serial_p
add wave -noupdate -color Gold -label serial_n /tb_top/u_sgmii_if/serial_n

# ----------------------------------------------------------------------------
# Link Status
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Link Status}
add wave -noupdate -color Cyan -label link_up       /tb_top/u_sgmii_if/link_up
add wave -noupdate             -label rx_comma_sync /tb_top/u_sgmii_if/rx_comma_sync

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
WaveRestoreZoom {0 ps} {2500 ns}
