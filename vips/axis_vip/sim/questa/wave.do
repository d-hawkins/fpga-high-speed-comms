onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock & Reset}
add wave -noupdate /tb_top/u_axis_if/aclk
add wave -noupdate /tb_top/u_axis_if/aresetn

add wave -noupdate -divider {AXI4-Stream Handshake}
add wave -noupdate /tb_top/u_axis_if/tvalid
add wave -noupdate /tb_top/u_axis_if/tready
add wave -noupdate /tb_top/u_axis_if/tlast

add wave -noupdate -divider {AXI4-Stream Payload & Sidebands}
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tdata
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tkeep
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tstrb
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tid
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tdest
add wave -noupdate -radix hexadecimal /tb_top/u_axis_if/tuser

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 220
configure wave -valuecolwidth 140
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
update
