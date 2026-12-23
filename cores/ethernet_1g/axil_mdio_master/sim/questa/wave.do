# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (axil_mdio_master)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clock & Reset}
add wave -noupdate -label aclk    /tb_top/aclk
add wave -noupdate -label aresetn /tb_top/aresetn

# ----------------------------------------------------------------------------
# AXI4-Lite Interface (u_axil_if)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {AXI4-Lite Write Channels}
add wave -noupdate -radix hexadecimal -label awaddr  /tb_top/u_axil_if/awaddr
add wave -noupdate -radix hexadecimal -label awprot  /tb_top/u_axil_if/awprot
add wave -noupdate                    -label awvalid /tb_top/u_axil_if/awvalid
add wave -noupdate                    -label awready /tb_top/u_axil_if/awready
add wave -noupdate -radix hexadecimal -label wdata   /tb_top/u_axil_if/wdata
add wave -noupdate -radix hexadecimal -label wstrb   /tb_top/u_axil_if/wstrb
add wave -noupdate                    -label wvalid  /tb_top/u_axil_if/wvalid
add wave -noupdate                    -label wready  /tb_top/u_axil_if/wready
add wave -noupdate -radix hexadecimal -label bresp   /tb_top/u_axil_if/bresp
add wave -noupdate                    -label bvalid  /tb_top/u_axil_if/bvalid
add wave -noupdate                    -label bready  /tb_top/u_axil_if/bready

add wave -noupdate -divider {AXI4-Lite Read Channels}
add wave -noupdate -radix hexadecimal -label araddr  /tb_top/u_axil_if/araddr
add wave -noupdate -radix hexadecimal -label arprot  /tb_top/u_axil_if/arprot
add wave -noupdate                    -label arvalid /tb_top/u_axil_if/arvalid
add wave -noupdate                    -label arready /tb_top/u_axil_if/arready
add wave -noupdate -radix hexadecimal -label rdata   /tb_top/u_axil_if/rdata
add wave -noupdate -radix hexadecimal -label rresp   /tb_top/u_axil_if/rresp
add wave -noupdate                    -label rvalid  /tb_top/u_axil_if/rvalid
add wave -noupdate                    -label rready  /tb_top/u_axil_if/rready

# ----------------------------------------------------------------------------
# MDIO Bus & Tri-State Control (u_mdio_if & u_dut)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {MDIO Bus & Tri-State}
add wave -noupdate -color Gold        -label mdc          /tb_top/u_mdio_if/mdc
add wave -noupdate -color Cyan        -label mdio_bus     /tb_top/u_mdio_if/mdio
add wave -noupdate                    -label dut_mdio_o   /tb_top/dut_mdio_o
add wave -noupdate                    -label dut_mdio_t   /tb_top/dut_mdio_t
add wave -noupdate                    -label dut_mdio_i   /tb_top/dut_mdio_i
add wave -noupdate                    -label slv_mdio_oe  /tb_top/u_mdio_if/slv_mdio_oe
add wave -noupdate                    -label slv_mdio_val /tb_top/u_mdio_if/slv_mdio_val

# ----------------------------------------------------------------------------
# PHY Sideband Pins & Interrupts (u_sb_if)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {PHY Sideband & IRQ}
add wave -noupdate                    -label phy_rst_n      /tb_top/u_sb_if/phy_rst_n
add wave -noupdate                    -label phy_int_n      /tb_top/u_sb_if/phy_int_n
add wave -noupdate -color Magenta     -label irq            /tb_top/u_sb_if/irq
add wave -noupdate                    -label phy_int_sticky /tb_top/u_dut/phy_int_sticky

# ----------------------------------------------------------------------------
# DUT Internal Registers & MDIO FSM (u_dut)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {DUT Registers & MDIO FSM}
add wave -noupdate                    -label state        /tb_top/u_dut/state
add wave -noupdate -radix unsigned    -label bit_cnt      /tb_top/u_dut/bit_cnt
add wave -noupdate -radix unsigned    -label clk_cnt      /tb_top/u_dut/clk_cnt
add wave -noupdate -radix unsigned    -label reg_clk_div  /tb_top/u_dut/reg_clk_div
add wave -noupdate                    -label reg_en       /tb_top/u_dut/reg_en
add wave -noupdate                    -label reg_c45_mode /tb_top/u_dut/reg_c45_mode
add wave -noupdate                    -label reg_pre_sup  /tb_top/u_dut/reg_pre_sup
add wave -noupdate                    -label start_txn    /tb_top/u_dut/start_txn
add wave -noupdate                    -label stat_busy    /tb_top/u_dut/stat_busy
add wave -noupdate                    -label stat_done    /tb_top/u_dut/stat_done
add wave -noupdate                    -label stat_no_ack  /tb_top/u_dut/stat_no_ack
add wave -noupdate -radix hexadecimal -label stat_rd_data /tb_top/u_dut/stat_rd_data

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
configure wave -namecolwidth 190
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {2500 ns}
