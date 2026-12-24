# ----------------------------------------------------------------------------
# wave.tcl
# Vivado XSIM waveform setup for tb_top (axil_vip)
# ----------------------------------------------------------------------------

# ----------------------------------------------------------------------------
# Clock & Reset
# ----------------------------------------------------------------------------
add_wave_divider "Clock & Reset"
add_wave /tb_top/u_axil_if/aclk
add_wave /tb_top/u_axil_if/aresetn

# ----------------------------------------------------------------------------
# Write Address (AW)
# ----------------------------------------------------------------------------
add_wave_divider "Write Address (AW)"
add_wave -radix hex /tb_top/u_axil_if/awaddr
add_wave -radix hex /tb_top/u_axil_if/awprot
add_wave            /tb_top/u_axil_if/awvalid
add_wave            /tb_top/u_axil_if/awready

# ----------------------------------------------------------------------------
# Write Data (W)
# ----------------------------------------------------------------------------
add_wave_divider "Write Data (W)"
add_wave -radix hex /tb_top/u_axil_if/wdata
add_wave -radix hex /tb_top/u_axil_if/wstrb
add_wave            /tb_top/u_axil_if/wvalid
add_wave            /tb_top/u_axil_if/wready

# ----------------------------------------------------------------------------
# Write Response (B)
# ----------------------------------------------------------------------------
add_wave_divider "Write Response (B)"
add_wave -radix hex /tb_top/u_axil_if/bresp
add_wave            /tb_top/u_axil_if/bvalid
add_wave            /tb_top/u_axil_if/bready

# ----------------------------------------------------------------------------
# Read Address (AR)
# ----------------------------------------------------------------------------
add_wave_divider "Read Address (AR)"
add_wave -radix hex /tb_top/u_axil_if/araddr
add_wave -radix hex /tb_top/u_axil_if/arprot
add_wave            /tb_top/u_axil_if/arvalid
add_wave            /tb_top/u_axil_if/arready

# ----------------------------------------------------------------------------
# Read Data (R)
# ----------------------------------------------------------------------------
add_wave_divider "Read Data (R)"
add_wave -radix hex /tb_top/u_axil_if/rdata
add_wave -radix hex /tb_top/u_axil_if/rresp
add_wave            /tb_top/u_axil_if/rvalid
add_wave            /tb_top/u_axil_if/rready
