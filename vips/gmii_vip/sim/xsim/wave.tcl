# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (gmii_vip)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add_wave_divider "Clock & Reset"
add_wave /tb_top/u_gmii_if/clk
add_wave /tb_top/u_gmii_if/clk_en
add_wave /tb_top/u_gmii_if/rst_n

# ----------------------------------------------------------------------------
# GMII Bus
# ----------------------------------------------------------------------------
add_wave_divider "GMII Bus"
add_wave            /tb_top/u_gmii_if/en
add_wave            /tb_top/u_gmii_if/er
add_wave -radix hex /tb_top/u_gmii_if/data
