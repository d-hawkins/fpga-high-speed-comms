# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (axil_mdio_master)
# ----------------------------------------------------------------------------

# Helper to add a divider header
proc add_divider {label} {
    add_wave_divider $label
}

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add_divider "Clock & Reset"
add_wave /tb_top/aclk
add_wave /tb_top/aresetn

# ----------------------------------------------------------------------------
# AXI4-Lite Interface (u_axil_if)
# ----------------------------------------------------------------------------
add_divider "AXI4-Lite Write Channels"
add_wave -radix hex /tb_top/u_axil_if/awaddr
add_wave -radix hex /tb_top/u_axil_if/awprot
add_wave            /tb_top/u_axil_if/awvalid
add_wave            /tb_top/u_axil_if/awready
add_wave -radix hex /tb_top/u_axil_if/wdata
add_wave -radix hex /tb_top/u_axil_if/wstrb
add_wave            /tb_top/u_axil_if/wvalid
add_wave            /tb_top/u_axil_if/wready
add_wave -radix hex /tb_top/u_axil_if/bresp
add_wave            /tb_top/u_axil_if/bvalid
add_wave            /tb_top/u_axil_if/bready

add_divider "AXI4-Lite Read Channels"
add_wave -radix hex /tb_top/u_axil_if/araddr
add_wave -radix hex /tb_top/u_axil_if/arprot
add_wave            /tb_top/u_axil_if/arvalid
add_wave            /tb_top/u_axil_if/arready
add_wave -radix hex /tb_top/u_axil_if/rdata
add_wave -radix hex /tb_top/u_axil_if/rresp
add_wave            /tb_top/u_axil_if/rvalid
add_wave            /tb_top/u_axil_if/rready

# ----------------------------------------------------------------------------
# MDIO Bus & Tri-State Control (u_mdio_if & u_dut)
# ----------------------------------------------------------------------------
add_divider "MDIO Bus & Tri-State"
add_wave -color Gold /tb_top/u_mdio_if/mdc
add_wave -color Cyan /tb_top/u_mdio_if/mdio
add_wave             /tb_top/dut_mdio_o
add_wave             /tb_top/dut_mdio_t
add_wave             /tb_top/dut_mdio_i
add_wave             /tb_top/u_mdio_if/slv_mdio_oe
add_wave             /tb_top/u_mdio_if/slv_mdio_val

# ----------------------------------------------------------------------------
# PHY Sideband Pins & Interrupts (u_sb_if)
# ----------------------------------------------------------------------------
add_divider "PHY Sideband & IRQ"
add_wave                /tb_top/u_sb_if/phy_rst_n
add_wave                /tb_top/u_sb_if/phy_int_n
add_wave -color Magenta /tb_top/u_sb_if/irq
add_wave                /tb_top/u_dut/phy_int_sticky

# ----------------------------------------------------------------------------
# DUT Internal Registers & MDIO FSM (u_dut)
# ----------------------------------------------------------------------------
add_divider "DUT Registers & MDIO FSM"
add_wave                /tb_top/u_dut/state
add_wave -radix dec     /tb_top/u_dut/bit_cnt
add_wave -radix dec     /tb_top/u_dut/clk_cnt
add_wave -radix dec     /tb_top/u_dut/reg_clk_div
add_wave                /tb_top/u_dut/reg_en
add_wave                /tb_top/u_dut/reg_c45_mode
add_wave                /tb_top/u_dut/reg_pre_sup
add_wave                /tb_top/u_dut/start_txn
add_wave                /tb_top/u_dut/stat_busy
add_wave                /tb_top/u_dut/stat_done
add_wave                /tb_top/u_dut/stat_no_ack
add_wave -radix hex     /tb_top/u_dut/stat_rd_data
