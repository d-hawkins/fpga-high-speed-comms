add_wave_group "Clock & Reset"
add_wave -into "Clock & Reset" /tb_top/aclk /tb_top/aresetn

add_wave_group "Ethernet Tunnel"
add_wave -into "Ethernet Tunnel" \
    /tb_top/s_eth_if/tdata /tb_top/s_eth_if/tvalid /tb_top/s_eth_if/tready /tb_top/s_eth_if/tlast \
    /tb_top/m_eth_if/tdata /tb_top/m_eth_if/tvalid /tb_top/m_eth_if/tready /tb_top/m_eth_if/tlast

add_wave_group "m_axi (Host -> FPGA)"
add_wave -into "m_axi (Host -> FPGA)" \
    /tb_top/m_axi_if/awaddr /tb_top/m_axi_if/awlen /tb_top/m_axi_if/awvalid /tb_top/m_axi_if/awready \
    /tb_top/m_axi_if/wdata /tb_top/m_axi_if/wstrb /tb_top/m_axi_if/wlast /tb_top/m_axi_if/wvalid /tb_top/m_axi_if/wready \
    /tb_top/m_axi_if/bresp /tb_top/m_axi_if/bvalid /tb_top/m_axi_if/bready \
    /tb_top/m_axi_if/araddr /tb_top/m_axi_if/arlen /tb_top/m_axi_if/arvalid /tb_top/m_axi_if/arready \
    /tb_top/m_axi_if/rdata /tb_top/m_axi_if/rresp /tb_top/m_axi_if/rlast /tb_top/m_axi_if/rvalid /tb_top/m_axi_if/rready
