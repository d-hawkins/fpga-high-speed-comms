# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (sgmii_vip)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# 625 MHz LVDS Clock & Reset
# ----------------------------------------------------------------------------
add_wave_divider "625 MHz LVDS Clock & Reset"
add_wave /tb_top/u_sgmii_if/clk625_p
add_wave /tb_top/u_sgmii_if/clk625_n
add_wave /tb_top/u_sgmii_if/rst_n

# ----------------------------------------------------------------------------
# SGMII Serial Lane
# ----------------------------------------------------------------------------
add_wave_divider "SGMII Serial Lane"
add_wave -color Gold /tb_top/u_sgmii_if/serial_p
add_wave -color Gold /tb_top/u_sgmii_if/serial_n

# ----------------------------------------------------------------------------
# Link Status
# ----------------------------------------------------------------------------
add_wave_divider "Link Status"
add_wave -color Cyan /tb_top/u_sgmii_if/link_up
add_wave             /tb_top/u_sgmii_if/rx_comma_sync
