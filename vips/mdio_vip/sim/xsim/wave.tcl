add_wave {{/tb_top/u_mdio_if/rst_n} {/tb_top/u_mdio_if/mdc} {/tb_top/u_mdio_if/mdio}}
add_wave {{/tb_top/u_mdio_if/mst_mdc_oe} {/tb_top/u_mdio_if/mst_mdio_oe} {/tb_top/u_mdio_if/mst_mdio_val}}
add_wave {{/tb_top/u_mdio_if/slv_mdio_oe} {/tb_top/u_mdio_if/slv_mdio_val}}
run all
