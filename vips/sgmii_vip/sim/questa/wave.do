onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {625 MHz LVDS Clock & Reset}
add wave -noupdate /tb_top/u_sgmii_if/clk625_p
add wave -noupdate /tb_top/u_sgmii_if/clk625_n
add wave -noupdate /tb_top/u_sgmii_if/rst_n

add wave -noupdate -divider {SGMII Serial Lane}
add wave -noupdate /tb_top/u_sgmii_if/serial_p
add wave -noupdate /tb_top/u_sgmii_if/serial_n

add wave -noupdate -divider {Link Status}
add wave -noupdate /tb_top/u_sgmii_if/link_up
add wave -noupdate /tb_top/u_sgmii_if/rx_comma_sync

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 220
configure wave -valuecolwidth 140
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
update
