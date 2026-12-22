onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {MDIO Bus Pins}
add wave -noupdate -color Gold   /tb_top/u_mdio_if/rst_n
add wave -noupdate -color Cyan   /tb_top/u_mdio_if/mdc
add wave -noupdate -color Yellow /tb_top/u_mdio_if/mdio

add wave -noupdate -divider {Master Driver Control}
add wave -noupdate /tb_top/u_mdio_if/mst_mdc_oe
add wave -noupdate /tb_top/u_mdio_if/mst_mdio_oe
add wave -noupdate /tb_top/u_mdio_if/mst_mdio_val

add wave -noupdate -divider {Slave Driver Control}
add wave -noupdate /tb_top/u_mdio_if/slv_mdio_oe
add wave -noupdate /tb_top/u_mdio_if/slv_mdio_val

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 230
configure wave -valuecolwidth 80
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
WaveRestoreZoom {0 ps} {2500 ns}
