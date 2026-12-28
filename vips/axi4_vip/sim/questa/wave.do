onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {Clock & Reset}
add wave -noupdate /tb_top/aclk
add wave -noupdate /tb_top/aresetn

add wave -noupdate -divider {AXI4 Write Address (AW)}
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/awid
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/awaddr
add wave -noupdate -radix unsigned    /tb_top/u_axi4_if/awlen
add wave -noupdate -radix unsigned    /tb_top/u_axi4_if/awsize
add wave -noupdate                    /tb_top/u_axi4_if/awburst
add wave -noupdate                    /tb_top/u_axi4_if/awvalid
add wave -noupdate                    /tb_top/u_axi4_if/awready

add wave -noupdate -divider {AXI4 Write Data & Resp (W / B)}
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/wdata
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/wstrb
add wave -noupdate                    /tb_top/u_axi4_if/wlast
add wave -noupdate                    /tb_top/u_axi4_if/wvalid
add wave -noupdate                    /tb_top/u_axi4_if/wready
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/bid
add wave -noupdate                    /tb_top/u_axi4_if/bresp
add wave -noupdate                    /tb_top/u_axi4_if/bvalid
add wave -noupdate                    /tb_top/u_axi4_if/bready

add wave -noupdate -divider {AXI4 Read Address & Data (AR / R)}
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/arid
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/araddr
add wave -noupdate -radix unsigned    /tb_top/u_axi4_if/arlen
add wave -noupdate                    /tb_top/u_axi4_if/arburst
add wave -noupdate                    /tb_top/u_axi4_if/arvalid
add wave -noupdate                    /tb_top/u_axi4_if/arready
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/rid
add wave -noupdate -radix hexadecimal /tb_top/u_axi4_if/rdata
add wave -noupdate                    /tb_top/u_axi4_if/rresp
add wave -noupdate                    /tb_top/u_axi4_if/rlast
add wave -noupdate                    /tb_top/u_axi4_if/rvalid
add wave -noupdate                    /tb_top/u_axi4_if/rready

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 260
configure wave -valuecolwidth 140
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {2500 ns}
