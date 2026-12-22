onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clocks, Resets & PG047 Status}
add wave -noupdate /tb_top/refclk625_p
add wave -noupdate /tb_top/clk125_out
add wave -noupdate /tb_top/reset
add wave -noupdate /tb_top/rst_125_out
add wave -noupdate /tb_top/mmcm_locked_out
add wave -noupdate /tb_top/idelay_rdy_out
add wave -noupdate /tb_top/sgmii_clk_en
add wave -noupdate /tb_top/speed_is_10_100
add wave -noupdate /tb_top/speed_is_100
add wave -noupdate -radix hexadecimal /tb_top/status_vector

add wave -noupdate -divider {MDIO Management}
add wave -noupdate /tb_top/u_mdio_if/mdc
add wave -noupdate /tb_top/u_mdio_if/mdio

add wave -noupdate -divider {SGMII LVDS Serial}
add wave -noupdate /tb_top/u_sgmii_rx_if/serial_p
add wave -noupdate /tb_top/u_sgmii_tx_if/serial_p

add wave -noupdate -divider {GMII TX & RX}
add wave -noupdate /tb_top/u_gmii_tx_if/en
add wave -noupdate -radix hexadecimal /tb_top/u_gmii_tx_if/data
add wave -noupdate /tb_top/u_gmii_rx_if/en
add wave -noupdate -radix hexadecimal /tb_top/u_gmii_rx_if/data

TreeUpdate [SetDefaultTree]
update
