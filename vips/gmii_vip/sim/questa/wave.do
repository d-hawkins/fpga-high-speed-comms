onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock & Reset}
add wave -noupdate /tb_top/u_gmii_if/clk
add wave -noupdate /tb_top/u_gmii_if/clk_en
add wave -noupdate /tb_top/u_gmii_if/rst_n

add wave -noupdate -divider {GMII Bus}
add wave -noupdate /tb_top/u_gmii_if/en
add wave -noupdate /tb_top/u_gmii_if/er
add wave -noupdate -radix hexadecimal /tb_top/u_gmii_if/data

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 220
configure wave -valuecolwidth 140
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
update
