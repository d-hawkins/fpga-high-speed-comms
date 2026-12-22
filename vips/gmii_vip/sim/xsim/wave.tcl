add_wave {{/tb_top/u_gmii_if/clk} {/tb_top/u_gmii_if/clk_en} {/tb_top/u_gmii_if/rst_n}}
add_wave {{/tb_top/u_gmii_if/en} {/tb_top/u_gmii_if/er}}
add_wave -radix hex {{/tb_top/u_gmii_if/data}}
run all
