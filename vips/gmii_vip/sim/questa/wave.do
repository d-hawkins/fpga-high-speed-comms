# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (gmii_vip)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clock & Reset}
add wave -noupdate -label clk    /tb_top/u_gmii_if/clk
add wave -noupdate -label clk_en /tb_top/u_gmii_if/clk_en
add wave -noupdate -label rst_n  /tb_top/u_gmii_if/rst_n

# ----------------------------------------------------------------------------
# GMII Bus
# ----------------------------------------------------------------------------
add wave -noupdate -divider {GMII Bus}
add wave -noupdate                    -label en   /tb_top/u_gmii_if/en
add wave -noupdate                    -label er   /tb_top/u_gmii_if/er
add wave -noupdate -radix hexadecimal -label data /tb_top/u_gmii_if/data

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
