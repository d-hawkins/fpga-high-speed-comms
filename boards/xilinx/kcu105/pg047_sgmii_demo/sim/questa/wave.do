onerror {resume}
quietly WaveActivateNextPane {} 0

# =============================================================================
# 1. Board Clocks & Resets
# =============================================================================
add wave -noupdate -divider {Board Clocks & Resets}
add wave -noupdate           /tb_top/cpu_reset
add wave -noupdate           /tb_top/dut/clk
add wave -noupdate           /tb_top/dut/reset_n
add wave -noupdate           /tb_top/eth_phy_rst_n
add wave -noupdate           /tb_top/eth_phy_sgmii_clk_p
add wave -noupdate           /tb_top/dut/eth_clk
add wave -noupdate           /tb_top/dut/eth_reset_n

# =============================================================================
# 2. System Block Design: u2_vip
# =============================================================================
add wave -noupdate -divider {AXI4 VIP}
add wave -noupdate /tb_top/dut/u4/axi_vip_AWREADY
add wave -noupdate /tb_top/dut/u4/axi_vip_AWVALID
add wave -noupdate /tb_top/dut/u4/axi_vip_AWPROT
add wave -noupdate /tb_top/dut/u4/axi_vip_AWADDR
add wave -noupdate /tb_top/dut/u4/axi_vip_WREADY
add wave -noupdate /tb_top/dut/u4/axi_vip_WVALID
add wave -noupdate /tb_top/dut/u4/axi_vip_WSTRB
add wave -noupdate /tb_top/dut/u4/axi_vip_WDATA
add wave -noupdate /tb_top/dut/u4/axi_vip_BREADY
add wave -noupdate /tb_top/dut/u4/axi_vip_BVALID
add wave -noupdate /tb_top/dut/u4/axi_vip_BRESP
add wave -noupdate /tb_top/dut/u4/axi_vip_ARREADY
add wave -noupdate /tb_top/dut/u4/axi_vip_ARVALID
add wave -noupdate /tb_top/dut/u4/axi_vip_ARPROT
add wave -noupdate /tb_top/dut/u4/axi_vip_ARADDR
add wave -noupdate /tb_top/dut/u4/axi_vip_RREADY
add wave -noupdate /tb_top/dut/u4/axi_vip_RVALID
add wave -noupdate /tb_top/dut/u4/axi_vip_RDATA
add wave -noupdate /tb_top/dut/u4/axi_vip_RRESP

# =============================================================================
# 2. System Block Design: u4_gpio (Internal AXI4-Lite & Ports)
# =============================================================================
add wave -noupdate -divider {System BD: u4_gpio}
add wave -noupdate -radix hexadecimal /tb_top/dut/control
add wave -noupdate -radix hexadecimal /tb_top/dut/status
add wave -noupdate -radix binary      /tb_top/led
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_awaddr
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_awvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_awready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_wdata
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_wstrb
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_wvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_wready
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_bvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_bready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_araddr
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_arvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_arready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/s_axi_rdata
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_rvalid
add wave -noupdate                    /tb_top/dut/u4/u4_gpio/s_axi_rready
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/gpio_io_o
add wave -noupdate -radix hexadecimal /tb_top/dut/u4/u4_gpio/gpio2_io_i

# =============================================================================
# 3. System Block Design: Exported AXI4-Lite Masters (M0 MDIO & M1 Bridge)
# =============================================================================
add wave -noupdate -divider {System BD: M0 AXI4-Lite (MDIO)}
add wave -noupdate -radix hexadecimal /tb_top/dut/s0_axil_awaddr
add wave -noupdate                    /tb_top/dut/s0_axil_awvalid
add wave -noupdate                    /tb_top/dut/s0_axil_awready
add wave -noupdate -radix hexadecimal /tb_top/dut/s0_axil_wdata
add wave -noupdate -radix hexadecimal /tb_top/dut/s0_axil_wstrb
add wave -noupdate                    /tb_top/dut/s0_axil_wvalid
add wave -noupdate                    /tb_top/dut/s0_axil_wready
add wave -noupdate -radix hexadecimal /tb_top/dut/s0_axil_araddr
add wave -noupdate                    /tb_top/dut/s0_axil_arvalid
add wave -noupdate                    /tb_top/dut/s0_axil_arready
add wave -noupdate -radix hexadecimal /tb_top/dut/s0_axil_rdata
add wave -noupdate                    /tb_top/dut/s0_axil_rvalid
add wave -noupdate                    /tb_top/dut/s0_axil_rready

add wave -noupdate -divider {System BD: M1 AXI4-Lite (Bridge CDC)}
add wave -noupdate -radix hexadecimal /tb_top/dut/s1_axil_awaddr
add wave -noupdate                    /tb_top/dut/s1_axil_awvalid
add wave -noupdate                    /tb_top/dut/s1_axil_awready
add wave -noupdate -radix hexadecimal /tb_top/dut/s1_axil_wdata
add wave -noupdate                    /tb_top/dut/s1_axil_wvalid
add wave -noupdate                    /tb_top/dut/s1_axil_wready
add wave -noupdate -radix hexadecimal /tb_top/dut/s1_axil_araddr
add wave -noupdate                    /tb_top/dut/s1_axil_arvalid
add wave -noupdate                    /tb_top/dut/s1_axil_arready
add wave -noupdate -radix hexadecimal /tb_top/dut/s1_axil_rdata
add wave -noupdate                    /tb_top/dut/s1_axil_rvalid
add wave -noupdate                    /tb_top/dut/s1_axil_rready

# =============================================================================
# 4. MDIO Bus (Master + External PHY IOBUF + PG047 PCS/PMA)
# =============================================================================
add wave -noupdate -divider {MDIO Bus}
add wave -noupdate -color Yellow /tb_top/dut/eth_phy_mdc
add wave -noupdate -color Yellow /tb_top/dut/eth_phy_mdio
add wave -noupdate                /tb_top/dut/mdio_i
add wave -noupdate                /tb_top/dut/mdio_o
add wave -noupdate                /tb_top/dut/mdio_t
add wave -noupdate                /tb_top/dut/eth_phy_mdio_o
add wave -noupdate                /tb_top/dut/sgmii_phy_mdio_o
add wave -noupdate                /tb_top/dut/sgmii_phy_mdio_t

# =============================================================================
# 5. AXIS-to-SGMII Bridge Status & AXI4-Stream Loopback
# =============================================================================
add wave -noupdate -divider {SGMII Bridge Status & Loopback}
add wave -noupdate -radix hexadecimal /tb_top/dut/eth_status_vector
add wave -noupdate                    /tb_top/dut/eth_an_interrupt
add wave -noupdate -radix hexadecimal /tb_top/dut/axis_tdata
add wave -noupdate                    /tb_top/dut/axis_tvalid
add wave -noupdate                    /tb_top/dut/axis_tready
add wave -noupdate                    /tb_top/dut/axis_tlast
add wave -noupdate                    /tb_top/dut/axis_tuser

# =============================================================================
# 6. Serial LVDS SGMII Differential Pairs
# =============================================================================
add wave -noupdate -divider {LVDS SGMII Serial}
add wave -noupdate /tb_top/dut/eth_phy_sgmii_rx_p
add wave -noupdate /tb_top/dut/eth_phy_sgmii_rx_n
add wave -noupdate /tb_top/dut/eth_phy_sgmii_tx_p
add wave -noupdate /tb_top/dut/eth_phy_sgmii_tx_n

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 260
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
update
WaveRestoreZoom {0 ps} {20 us}
