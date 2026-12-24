# ----------------------------------------------------------------------------
# wave.do
# QuestaSim waveform setup for tb_top (axil_vip)
# ----------------------------------------------------------------------------

onerror {resume}
quietly WaveActivateNextPane {} 0

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Clock & Reset}
add wave -noupdate -label aclk    /tb_top/u_axil_if/aclk
add wave -noupdate -label aresetn /tb_top/u_axil_if/aresetn

# ----------------------------------------------------------------------------
# Write Address (AW)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Write Address (AW)}
add wave -noupdate -radix hexadecimal -label awaddr  /tb_top/u_axil_if/awaddr
add wave -noupdate -radix hexadecimal -label awprot  /tb_top/u_axil_if/awprot
add wave -noupdate                    -label awvalid /tb_top/u_axil_if/awvalid
add wave -noupdate                    -label awready /tb_top/u_axil_if/awready

# ----------------------------------------------------------------------------
# Write Data (W)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Write Data (W)}
add wave -noupdate -radix hexadecimal -label wdata  /tb_top/u_axil_if/wdata
add wave -noupdate -radix hexadecimal -label wstrb  /tb_top/u_axil_if/wstrb
add wave -noupdate                    -label wvalid /tb_top/u_axil_if/wvalid
add wave -noupdate                    -label wready /tb_top/u_axil_if/wready

# ----------------------------------------------------------------------------
# Write Response (B)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Write Response (B)}
add wave -noupdate -radix hexadecimal -label bresp  /tb_top/u_axil_if/bresp
add wave -noupdate                    -label bvalid /tb_top/u_axil_if/bvalid
add wave -noupdate                    -label bready /tb_top/u_axil_if/bready

# ----------------------------------------------------------------------------
# Read Address (AR)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Read Address (AR)}
add wave -noupdate -radix hexadecimal -label araddr  /tb_top/u_axil_if/araddr
add wave -noupdate -radix hexadecimal -label arprot  /tb_top/u_axil_if/arprot
add wave -noupdate                    -label arvalid /tb_top/u_axil_if/arvalid
add wave -noupdate                    -label arready /tb_top/u_axil_if/arready

# ----------------------------------------------------------------------------
# Read Data (R)
# ----------------------------------------------------------------------------
add wave -noupdate -divider {Read Data (R)}
add wave -noupdate -radix hexadecimal -label rdata  /tb_top/u_axil_if/rdata
add wave -noupdate -radix hexadecimal -label rresp  /tb_top/u_axil_if/rresp
add wave -noupdate                    -label rvalid /tb_top/u_axil_if/rvalid
add wave -noupdate                    -label rready /tb_top/u_axil_if/rready

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 175
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
WaveRestoreZoom {0 ps} {600 ns}
