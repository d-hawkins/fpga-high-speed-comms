# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (mdio_vip)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# MDIO Bus Pins
# ----------------------------------------------------------------------------
add wave -noupdate -divider {MDIO Bus Pins}
add wave -noupdate -color Gold   -label rst_n /tb_top/u_mdio_if/rst_n
add wave -noupdate -color Cyan   -label mdc   /tb_top/u_mdio_if/mdc
add wave -noupdate -color Yellow -label mdio  /tb_top/u_mdio_if/mdio

# ----------------------------------------------------------------------------
# Master Driver Control
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Master Driver Control}
add wave -noupdate -label mst_mdc_oe   /tb_top/u_mdio_if/mst_mdc_oe
add wave -noupdate -label mst_mdio_oe  /tb_top/u_mdio_if/mst_mdio_oe
add wave -noupdate -label mst_mdio_val /tb_top/u_mdio_if/mst_mdio_val

# ----------------------------------------------------------------------------
# Slave Driver Control
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Slave Driver Control}
add wave -noupdate -label slv_mdio_oe  /tb_top/u_mdio_if/slv_mdio_oe
add wave -noupdate -label slv_mdio_val /tb_top/u_mdio_if/slv_mdio_val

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
