add_wave {{/tb_top/refclk625_p} {/tb_top/clk125_out} {/tb_top/reset} {/tb_top/rst_125_out}}
add_wave {{/tb_top/mmcm_locked_out} {/tb_top/idelay_rdy_out} {/tb_top/sgmii_clk_en} {/tb_top/speed_is_10_100} {/tb_top/speed_is_100}}
add_wave -radix hex {{/tb_top/status_vector}}
add_wave {{/tb_top/u_mdio_if/mdc} {/tb_top/u_mdio_if/mdio}}
add_wave {{/tb_top/u_sgmii_rx_if/serial_p} {/tb_top/u_sgmii_tx_if/serial_p}}
add_wave {{/tb_top/u_gmii_tx_if/en} {/tb_top/u_gmii_tx_if/data} {/tb_top/u_gmii_rx_if/en} {/tb_top/u_gmii_rx_if/data}}
run all
