add_wave {{/tb_top/u_axis_if/aclk} {/tb_top/u_axis_if/aresetn}}
add_wave {{/tb_top/u_axis_if/tvalid} {/tb_top/u_axis_if/tready} {/tb_top/u_axis_if/tlast}}
add_wave -radix hex {{/tb_top/u_axis_if/tdata} {/tb_top/u_axis_if/tkeep} {/tb_top/u_axis_if/tstrb}}
add_wave -radix hex {{/tb_top/u_axis_if/tid} {/tb_top/u_axis_if/tdest} {/tb_top/u_axis_if/tuser}}
run all
