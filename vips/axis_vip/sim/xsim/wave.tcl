# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (axis_vip)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add_wave_divider "Clock & Reset"
add_wave /tb_top/u_axis_if/aclk
add_wave /tb_top/u_axis_if/aresetn

# ----------------------------------------------------------------------------
# AXI4-Stream Handshake
# ----------------------------------------------------------------------------
add_wave_divider "AXI4-Stream Handshake"
add_wave /tb_top/u_axis_if/tvalid
add_wave /tb_top/u_axis_if/tready
add_wave /tb_top/u_axis_if/tlast

# ----------------------------------------------------------------------------
# AXI4-Stream Payload & Sidebands
# ----------------------------------------------------------------------------
add_wave_divider "AXI4-Stream Payload & Sidebands"
add_wave -radix hex /tb_top/u_axis_if/tdata
add_wave -radix hex /tb_top/u_axis_if/tkeep
add_wave -radix hex /tb_top/u_axis_if/tstrb
add_wave -radix hex /tb_top/u_axis_if/tid
add_wave -radix hex /tb_top/u_axis_if/tdest
add_wave -radix hex /tb_top/u_axis_if/tuser
