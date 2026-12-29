onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Board Clocks & Resets}
add wave -noupdate /tb_top/cpu_reset
add wave -noupdate /tb_top/clk_125mhz_p
add wave -noupdate /tb_top/clk_300mhz_p
add wave -noupdate /tb_top/dut/eth_clk
add wave -noupdate /tb_top/dut/eth_reset_n
add wave -noupdate /tb_top/dut/ddr4_calib_complete
add wave -noupdate -radix hexadecimal /tb_top/dut/status
add wave -noupdate -radix hexadecimal /tb_top/dut/led

add wave -noupdate -divider {AXI4-Lite Control & GPIO Polling}
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_araddr
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_arvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_arready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_rdata
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_rresp
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_rvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_rready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_awaddr
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_awvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_awready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_wdata
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_wvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_wready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/gpio_io_o
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/gpio2_io_i

add wave -noupdate -divider {SGMII Serial & MDIO}
add wave -noupdate /tb_top/eth_phy_rst_n
add wave -noupdate /tb_top/u_sgmii_rx_if/serial_p
add wave -noupdate /tb_top/u_sgmii_tx_if/serial_p
add wave -noupdate -radix hexadecimal /tb_top/dut/eth_status_vector

add wave -noupdate -divider {Ethernet <-> AXI4 Bridge Streams (125 MHz)}
add wave -noupdate -radix hexadecimal /tb_top/dut/eth_rx_tdata
add wave -noupdate                    /tb_top/dut/eth_rx_tvalid
add wave -noupdate                    /tb_top/dut/eth_rx_tready
add wave -noupdate                    /tb_top/dut/eth_rx_tlast
add wave -noupdate -radix hexadecimal /tb_top/dut/eth_tx_tdata
add wave -noupdate                    /tb_top/dut/eth_tx_tvalid
add wave -noupdate                    /tb_top/dut/eth_tx_tready
add wave -noupdate                    /tb_top/dut/eth_tx_tlast

add wave -noupdate -divider {AXI4 Full Master -> DDR4 (64-bit)}
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_awaddr
add wave -noupdate -radix unsigned    /tb_top/dut/ddr_axi_awlen
add wave -noupdate                    /tb_top/dut/ddr_axi_awvalid
add wave -noupdate                    /tb_top/dut/ddr_axi_awready
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_wdata
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_wstrb
add wave -noupdate                    /tb_top/dut/ddr_axi_wlast
add wave -noupdate                    /tb_top/dut/ddr_axi_wvalid
add wave -noupdate                    /tb_top/dut/ddr_axi_wready
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_bresp
add wave -noupdate                    /tb_top/dut/ddr_axi_bvalid
add wave -noupdate                    /tb_top/dut/ddr_axi_bready
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_araddr
add wave -noupdate -radix unsigned    /tb_top/dut/ddr_axi_arlen
add wave -noupdate                    /tb_top/dut/ddr_axi_arvalid
add wave -noupdate                    /tb_top/dut/ddr_axi_arready
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_rdata
add wave -noupdate -radix hexadecimal /tb_top/dut/ddr_axi_rresp
add wave -noupdate                    /tb_top/dut/ddr_axi_rlast
add wave -noupdate                    /tb_top/dut/ddr_axi_rvalid
add wave -noupdate                    /tb_top/dut/ddr_axi_rready

add wave -noupdate -divider {KCU105 Physical DDR4 Pins}
add wave -noupdate /tb_top/ddr4_reset_n
add wave -noupdate /tb_top/ddr4_ck_t
add wave -noupdate /tb_top/ddr4_cke
add wave -noupdate /tb_top/ddr4_cs_n
add wave -noupdate /tb_top/ddr4_act_n
add wave -noupdate /tb_top/ddr4_bg
add wave -noupdate -radix hexadecimal /tb_top/ddr4_ba
add wave -noupdate -radix hexadecimal /tb_top/ddr4_adr
add wave -noupdate -radix hexadecimal /tb_top/ddr4_dqs_t
add wave -noupdate -radix hexadecimal /tb_top/ddr4_dq

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 280
configure wave -valuecolwidth 160
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {50000 ns}
