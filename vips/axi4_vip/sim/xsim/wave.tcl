add_wave_group "Clock & Reset"
add_wave -into "Clock & Reset" /tb_top/aclk /tb_top/aresetn

add_wave_group "AXI4 Write (AW / W / B)"
add_wave -into "AXI4 Write (AW / W / B)" \
    /tb_top/u_axi4_if/awid /tb_top/u_axi4_if/awaddr /tb_top/u_axi4_if/awlen \
    /tb_top/u_axi4_if/awburst /tb_top/u_axi4_if/awvalid /tb_top/u_axi4_if/awready \
    /tb_top/u_axi4_if/wdata /tb_top/u_axi4_if/wstrb /tb_top/u_axi4_if/wlast \
    /tb_top/u_axi4_if/wvalid /tb_top/u_axi4_if/wready \
    /tb_top/u_axi4_if/bid /tb_top/u_axi4_if/bresp /tb_top/u_axi4_if/bvalid /tb_top/u_axi4_if/bready

add_wave_group "AXI4 Read (AR / R)"
add_wave -into "AXI4 Read (AR / R)" \
    /tb_top/u_axi4_if/arid /tb_top/u_axi4_if/araddr /tb_top/u_axi4_if/arlen \
    /tb_top/u_axi4_if/arburst /tb_top/u_axi4_if/arvalid /tb_top/u_axi4_if/arready \
    /tb_top/u_axi4_if/rid /tb_top/u_axi4_if/rdata /tb_top/u_axi4_if/rresp \
    /tb_top/u_axi4_if/rlast /tb_top/u_axi4_if/rvalid /tb_top/u_axi4_if/rready
