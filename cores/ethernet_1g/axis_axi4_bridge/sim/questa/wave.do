onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock & Reset}
add wave -noupdate /tb_top/aclk
add wave -noupdate /tb_top/aresetn

add wave -noupdate -divider {Ethernet Tunnel (s_axis_eth / m_axis_eth)}
add wave -noupdate -radix hexadecimal /tb_top/s_eth_if/tdata
add wave -noupdate                    /tb_top/s_eth_if/tvalid
add wave -noupdate                    /tb_top/s_eth_if/tready
add wave -noupdate                    /tb_top/s_eth_if/tlast
add wave -noupdate -radix hexadecimal /tb_top/m_eth_if/tdata
add wave -noupdate                    /tb_top/m_eth_if/tvalid
add wave -noupdate                    /tb_top/m_eth_if/tready
add wave -noupdate                    /tb_top/m_eth_if/tlast

add wave -noupdate -divider {m_axi (Host -> FPGA Master)}
add wave -noupdate -radix hexadecimal /tb_top/m_axi_if/awaddr
add wave -noupdate -radix unsigned    /tb_top/m_axi_if/awlen
add wave -noupdate                    /tb_top/m_axi_if/awvalid
add wave -noupdate                    /tb_top/m_axi_if/awready
add wave -noupdate -radix hexadecimal /tb_top/m_axi_if/wdata
add wave -noupdate -radix hexadecimal /tb_top/m_axi_if/wstrb
add wave -noupdate                    /tb_top/m_axi_if/wlast
add wave -noupdate                    /tb_top/m_axi_if/wvalid
add wave -noupdate                    /tb_top/m_axi_if/wready
add wave -noupdate                    /tb_top/m_axi_if/bresp
add wave -noupdate                    /tb_top/m_axi_if/bvalid
add wave -noupdate                    /tb_top/m_axi_if/bready
add wave -noupdate -radix hexadecimal /tb_top/m_axi_if/araddr
add wave -noupdate -radix unsigned    /tb_top/m_axi_if/arlen
add wave -noupdate                    /tb_top/m_axi_if/arvalid
add wave -noupdate                    /tb_top/m_axi_if/arready
add wave -noupdate -radix hexadecimal /tb_top/m_axi_if/rdata
add wave -noupdate                    /tb_top/m_axi_if/rresp
add wave -noupdate                    /tb_top/m_axi_if/rlast
add wave -noupdate                    /tb_top/m_axi_if/rvalid
add wave -noupdate                    /tb_top/m_axi_if/rready

add wave -noupdate -divider {s_axi (FPGA Master -> Host Slave)}
add wave -noupdate -radix hexadecimal /tb_top/s_axi_if/awaddr
add wave -noupdate -radix unsigned    /tb_top/s_axi_if/awlen
add wave -noupdate                    /tb_top/s_axi_if/awvalid
add wave -noupdate                    /tb_top/s_axi_if/awready
add wave -noupdate -radix hexadecimal /tb_top/s_axi_if/wdata
add wave -noupdate                    /tb_top/s_axi_if/wlast
add wave -noupdate                    /tb_top/s_axi_if/wvalid
add wave -noupdate                    /tb_top/s_axi_if/wready
add wave -noupdate                    /tb_top/s_axi_if/bresp
add wave -noupdate                    /tb_top/s_axi_if/bvalid
add wave -noupdate                    /tb_top/s_axi_if/bready
add wave -noupdate -radix hexadecimal /tb_top/s_axi_if/araddr
add wave -noupdate -radix unsigned    /tb_top/s_axi_if/arlen
add wave -noupdate                    /tb_top/s_axi_if/arvalid
add wave -noupdate                    /tb_top/s_axi_if/arready
add wave -noupdate -radix hexadecimal /tb_top/s_axi_if/rdata
add wave -noupdate                    /tb_top/s_axi_if/rresp
add wave -noupdate                    /tb_top/s_axi_if/rlast
add wave -noupdate                    /tb_top/s_axi_if/rvalid
add wave -noupdate                    /tb_top/s_axi_if/rready

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 260
configure wave -valuecolwidth 140
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {3000 ns}
