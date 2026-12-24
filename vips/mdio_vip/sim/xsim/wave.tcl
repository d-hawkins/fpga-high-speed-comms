# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (mdio_vip)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# MDIO Bus Pins
# ----------------------------------------------------------------------------
add_wave_divider "MDIO Bus Pins"
add_wave -color Gold   /tb_top/u_mdio_if/rst_n
add_wave -color Cyan   /tb_top/u_mdio_if/mdc
add_wave -color Yellow /tb_top/u_mdio_if/mdio

# ----------------------------------------------------------------------------
# Master Driver Control
# ----------------------------------------------------------------------------
add_wave_divider "Master Driver Control"
add_wave /tb_top/u_mdio_if/mst_mdc_oe
add_wave /tb_top/u_mdio_if/mst_mdio_oe
add_wave /tb_top/u_mdio_if/mst_mdio_val

# ----------------------------------------------------------------------------
# Slave Driver Control
# ----------------------------------------------------------------------------
add_wave_divider "Slave Driver Control"
add_wave /tb_top/u_mdio_if/slv_mdio_oe
add_wave /tb_top/u_mdio_if/slv_mdio_val
