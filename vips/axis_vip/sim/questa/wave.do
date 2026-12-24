# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (axis_vip)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clock & Reset}
add wave -noupdate -label aclk    /tb_top/u_axis_if/aclk
add wave -noupdate -label aresetn /tb_top/u_axis_if/aresetn

# ----------------------------------------------------------------------------
# AXI4-Stream Handshake
# ----------------------------------------------------------------------------
add wave -noupdate -divider {AXI4-Stream Handshake}
add wave -noupdate -label tvalid /tb_top/u_axis_if/tvalid
add wave -noupdate -label tready /tb_top/u_axis_if/tready
add wave -noupdate -label tlast  /tb_top/u_axis_if/tlast

# ----------------------------------------------------------------------------
# AXI4-Stream Payload & Sidebands
# ----------------------------------------------------------------------------
add wave -noupdate -divider {AXI4-Stream Payload & Sidebands}
add wave -noupdate -radix hexadecimal -label tdata /tb_top/u_axis_if/tdata
add wave -noupdate -radix hexadecimal -label tkeep /tb_top/u_axis_if/tkeep
add wave -noupdate -radix hexadecimal -label tstrb /tb_top/u_axis_if/tstrb
add wave -noupdate -radix hexadecimal -label tid   /tb_top/u_axis_if/tid
add wave -noupdate -radix hexadecimal -label tdest /tb_top/u_axis_if/tdest
add wave -noupdate -radix hexadecimal -label tuser /tb_top/u_axis_if/tuser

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
WaveRestoreZoom {0 ps} {600 ns}
