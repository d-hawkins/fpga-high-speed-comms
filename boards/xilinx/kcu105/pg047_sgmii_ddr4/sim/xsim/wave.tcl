add_wave_group "Board Clocks & Status"
add_wave -into "Board Clocks & Status" \
    /tb_top/cpu_reset /tb_top/clk_125mhz_p /tb_top/clk_300mhz_p \
    /tb_top/dut/eth_clk /tb_top/dut/eth_reset_n \
    /tb_top/dut/ddr4_calib_complete /tb_top/dut/status /tb_top/dut/led

add_wave_group "AXI4-Lite Control & GPIO Polling"
add_wave -into "AXI4-Lite Control & GPIO Polling" \
    /tb_top/dut/u4/u4_gpio/s_axi_araddr /tb_top/dut/u4/u4_gpio/s_axi_arvalid /tb_top/dut/u4/u4_gpio/s_axi_arready \
    /tb_top/dut/u4/u4_gpio/s_axi_rdata /tb_top/dut/u4/u4_gpio/s_axi_rresp /tb_top/dut/u4/u4_gpio/s_axi_rvalid /tb_top/dut/u4/u4_gpio/s_axi_rready \
    /tb_top/dut/u4/u4_gpio/s_axi_awaddr /tb_top/dut/u4/u4_gpio/s_axi_awvalid /tb_top/dut/u4/u4_gpio/s_axi_awready \
    /tb_top/dut/u4/u4_gpio/s_axi_wdata /tb_top/dut/u4/u4_gpio/s_axi_wvalid /tb_top/dut/u4/u4_gpio/s_axi_wready \
    /tb_top/dut/u4/u4_gpio/gpio_io_o /tb_top/dut/u4/u4_gpio/gpio2_io_i

add_wave_group "SGMII & MDIO"
add_wave -into "SGMII & MDIO" \
    /tb_top/eth_phy_rst_n /tb_top/u_sgmii_rx_if/serial_p /tb_top/u_sgmii_tx_if/serial_p \
    /tb_top/dut/eth_status_vector

add_wave_group "Ethernet <-> AXI4 Bridge Streams"
add_wave -into "Ethernet <-> AXI4 Bridge Streams" \
    /tb_top/dut/eth_rx_tdata /tb_top/dut/eth_rx_tvalid /tb_top/dut/eth_rx_tready /tb_top/dut/eth_rx_tlast \
    /tb_top/dut/eth_tx_tdata /tb_top/dut/eth_tx_tvalid /tb_top/dut/eth_tx_tready /tb_top/dut/eth_tx_tlast

add_wave_group "AXI4 Full Master -> DDR4"
add_wave -into "AXI4 Full Master -> DDR4" \
    /tb_top/dut/ddr_axi_awaddr /tb_top/dut/ddr_axi_awlen /tb_top/dut/ddr_axi_awvalid /tb_top/dut/ddr_axi_awready \
    /tb_top/dut/ddr_axi_wdata /tb_top/dut/ddr_axi_wstrb /tb_top/dut/ddr_axi_wlast /tb_top/dut/ddr_axi_wvalid /tb_top/dut/ddr_axi_wready \
    /tb_top/dut/ddr_axi_bresp /tb_top/dut/ddr_axi_bvalid /tb_top/dut/ddr_axi_bready \
    /tb_top/dut/ddr_axi_araddr /tb_top/dut/ddr_axi_arlen /tb_top/dut/ddr_axi_arvalid /tb_top/dut/ddr_axi_arready \
    /tb_top/dut/ddr_axi_rdata /tb_top/dut/ddr_axi_rresp /tb_top/dut/ddr_axi_rlast /tb_top/dut/ddr_axi_rvalid /tb_top/dut/ddr_axi_rready

add_wave_group "Physical DDR4 Pins"
add_wave -into "Physical DDR4 Pins" \
    /tb_top/ddr4_reset_n /tb_top/ddr4_ck_t /tb_top/ddr4_cke /tb_top/ddr4_cs_n \
    /tb_top/ddr4_act_n /tb_top/ddr4_bg /tb_top/ddr4_ba /tb_top/ddr4_adr \
    /tb_top/ddr4_dqs_t /tb_top/ddr4_dq
