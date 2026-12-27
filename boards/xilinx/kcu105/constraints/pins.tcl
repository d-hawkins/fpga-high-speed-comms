# -----------------------------------------------------------------------------
# pins.tcl
#
# 12/23/2026 D. W. Hawkins (dwh@caltech.edu)
#
# Xilinx Kintex UltraScale KCU105 constraints procedures.
#
# This script defines 'master' constraints procedures. Projects can modify
# the constraints for project-specific needs  eg.  change a pin I/O standard
# from the default setting.
#
# -----------------------------------------------------------------------------
# Notes
# ------
#
# 1. Vivado 'unmanaged' constraints file
#
#    This file is a Vivado 'unmanaged' constraints file. It will not be
#    modified by Vivado and supports all Tcl constructs. XDC files support
#    very limited Tcl syntax  eg.  no conditional logic.
#
# 2. Multi-bit bus indexing
#
#    Multi-bit bus pin assignments are defined using paranthesis  rather
#    than square brackets  so that the dictionary script procedures work
#    in any Tcl interpreter (not just Vivado). The paranthesis are converted
#    to square brackets before calls to Vivado set_property.
#
# -----------------------------------------------------------------------------
# References
# ----------
#
# [1] Xilinx  "KCU105 EVALUATION PLATFORM HW-U1-KCU105 schematic"
#     version 1.1  5/20/2015.
#
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Pins Constraints Dictionary
# -----------------------------------------------------------------------------
#
# These are the default constraints.
#
# A synthesis script reads the default constraints and applies project-specific
# changes  for example:
#  * Rename pins (eg.  FMC carrier signals to match the module)
#  * Modify pin constraints (eg.  change the FMC I/O standard  or add
#    drive strength  and slew rate for output signals).
#
proc get_pin_constraints {} {

	# -------------------------------------------------------------------------
	# Reset
	# -------------------------------------------------------------------------
	#
	# CPU_RESET (p7 and p41 [1])
	# * push button  normally low  active high
	# * no external debounce
	# * Bank 64 HR  1.8V
	dict set pin cpu_reset {PACKAGE_PIN AN8  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Clocks
	# -------------------------------------------------------------------------
	#
	# * Si5335A clock generator (p34 [1])
	#   - 300MHz  125MHz  90MHz  and 33.333MHz output clocks
	# * Schematic net names:
	#   SYSCLK_300  300MHz
	#   CLK_125MHZ  125MHz
	#   FPGA_EMCCLK 90MHz
	#   SYSCTLR_CLK 33.333MHz (routes only to the Zynq)
	#
	# 300MHz LVDS clock with 100-ohm off-chip termination (p4 [1])
	# * Bank 45 HP  1.2V
	# * UG917  p31  Table 1-8 indicates the I/O standard is LVDS
	#   (these constraints were tested using the 'blinky' design)
	#dict set pin clk_300mhz_p {PACKAGE_PIN AK17  IOSTANDARD LVDS  OFFCHIP_TERM NONE}
	#dict set pin clk_300mhz_n {PACKAGE_PIN AK16  IOSTANDARD LVDS  OFFCHIP_TERM NONE}
	#
	# The KCU105 XDC file used IOSTANDARD DIFF_SSTL12 and ODT RTT_48
	# however  the IBERT design used ODT RTT_NONE (the default value).
	dict set pin clk_300mhz_p {PACKAGE_PIN AK17  IOSTANDARD DIFF_SSTL12}
	dict set pin clk_300mhz_n {PACKAGE_PIN AK16  IOSTANDARD DIFF_SSTL12}
	#
	# 125MHz LVDS clock with 100-ohm off-chip termination (p8 [1])
	# * Bank 66 HP  1.8V
	dict set pin clk_125mhz_p {PACKAGE_PIN G10  IOSTANDARD LVDS  OFFCHIP_TERM NONE}
	dict set pin clk_125mhz_n {PACKAGE_PIN F10  IOSTANDARD LVDS  OFFCHIP_TERM NONE}
	#
	# 90MHz LVCMOS clock (p7 [1])
	# * EMCCLK External Master Configuration Clock (see UG570 for details)
	# * Bank 65 HR  1.8V
	#
	# The use of EMCCLK as a clock source to the design requires either setting
	# CLOCK_DEDICATE_ROUTE to false  or using STARTUPE3 CFGCLK.
	dict set pin clk_90mhz {PACKAGE_PIN K20  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Transceiver Reference Clocks (REFCLKs)
	# -------------------------------------------------------------------------
	#
	# The transceiver banks are on p10 of the schematic [1].
	#
	# Bank   REFCLK0           REFCLK1
	# ----   -------           -------
	#  224   AF6/AF5 (none)    AD6/AD5 (none)
	#  225   Y6/Y5   PCIe      Y6/Y5   (none)
	#  226   V6/V5   SMA       T6/T5   FMC-LPC
	#  227   P6/P5   Si570     M6/M5   Si5328
	#  228   K6/K5   FMC-HPC0  H6/H5   FMC-HPC1
	#
	# The Si570 generates 156.25MHz by default.
	#
	# The Si5328 is not programmed by default. The Zynq system controller needs
	# to be used to program the I2C device  and to restore the configuration at
	# power on.
	#
	# UG917  p31  Table 1-8 indicates that the I/O standard for REFCLKs does
	# not matter  since they are AC-coupled and meet the requirements of
	# the transceiver REFCLK interface.
	#
	# Bank 227 REFCLKs
	dict set pin si570_refclk_p  {PACKAGE_PIN P6}
	dict set pin si570_refclk_n  {PACKAGE_PIN P5}
	dict set pin si5328_refclk_p {PACKAGE_PIN M6}
	dict set pin si5328_refclk_n {PACKAGE_PIN M5}

	# -------------------------------------------------------------------------
	# 4 position DIP switch
	# -------------------------------------------------------------------------
	#
	# * SW12 p41  FPGA connections p4 [1]
	# * Each DIP switch has a 1k pull-down and the switch connects directly
	#   to 1.2V (no series current limiting resistor)
	# * Bank 45 HP  1.2V
	dict set pin sw(0) {PACKAGE_PIN AN16  IOSTANDARD LVCMOS12  OFFCHIP_TERM NONE}
	dict set pin sw(1) {PACKAGE_PIN AN19  IOSTANDARD LVCMOS12  OFFCHIP_TERM NONE}
	dict set pin sw(2) {PACKAGE_PIN AP18  IOSTANDARD LVCMOS12  OFFCHIP_TERM NONE}
	dict set pin sw(3) {PACKAGE_PIN AN14  IOSTANDARD LVCMOS12  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Green LEDs
	# -------------------------------------------------------------------------
	#
	# * LEDs on p41  level translators p42  FPGA connections p7 [1]
	# * LED[1:0] on Bank 64 HR  1.8V
	# * LED[7:2] on Bank 65 HR  1.8V
	dict set pin led(0)  {PACKAGE_PIN AP8  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(1)  {PACKAGE_PIN H23  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(2)  {PACKAGE_PIN P20  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(3)  {PACKAGE_PIN P21  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(4)  {PACKAGE_PIN N22  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(5)  {PACKAGE_PIN M22  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(6)  {PACKAGE_PIN R23  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin led(7)  {PACKAGE_PIN P23  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Push Buttons
	# -------------------------------------------------------------------------
	#
	# * Push buttons on p41  FPGA connections p7 [1]
	# * Each push button has a 1k pull-down and the switch connects through
	#   100-ohms to 1.8V
	# * Push button schematic name mapping (clockwise)
	#
	#   Schematic net   FPGA name
	#   -------------   ---------
	#     GPIO_SW_N       pb[0]
	#     GPIO_SW_E       pb[1]
	#     GPIO_SW_S       pb[2]
	#     GPIO_SW_W       pb[3]
	#     GPIO_SW_C       pb[4]
	#
	# * Bank 64 HR  1.8V
	dict set pin pb(0) {PACKAGE_PIN AD10  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin pb(1) {PACKAGE_PIN AE8   IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin pb(2) {PACKAGE_PIN AF8   IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin pb(3) {PACKAGE_PIN AF9   IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin pb(4) {PACKAGE_PIN AE10  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# UART Interface
	# -------------------------------------------------------------------------
	#
	# * SiLabs CP2105 USB UART
	#   - UART1 SCI connects to the Kintex
	#   - UART2 ECI connects to the Zynq
	#   - USB 12Mbps device with baud rates to 921600bps
	# * UART on p40  FPGA connections p7 [1]
	# * UART schematic net name mapping (note the direction and name changes)
	#
	#   Schematic net  CP2105 dir  FPGA pin  FPGA name  FPGA dir
	#   -------------  ----------  --------  ---------  --------
	#   USB_UART_TX      out         G25      uart_rx    in
	#   USB_UART_RX      in          K26      uart_tx    out
	#   USB_UART_RTS     out         K27      uart_cts   in
	#   USB_UART_CTS     in          L23      uart_rts   out
	#
	#   UG917  p54  Table 1-17 has similar information on the pin directions
	#   except for some reason that document only switches TX and RX  not
	#   CTS and RTS too. This script switches both TX+RX and RTS+CTS between
	#   the CP2105 and the FPGA.
	#
	# * Bank 65 HR  1.8V
	#
	# FPGA UART outputs
	dict set pin uart_tx  {PACKAGE_PIN K26  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	dict set pin uart_rts {PACKAGE_PIN L23  IOSTANDARD LVCMOS18  SLEW SLOW  DRIVE 8  OFFCHIP_TERM NONE}
	#
	# FPGA UART inputs
	dict set pin uart_rx  {PACKAGE_PIN G25  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin uart_cts {PACKAGE_PIN K27  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# I2C Interface
	# -------------------------------------------------------------------------
	#
	# The I2C bus is in common to the FPGA and Zynq SYS
	# - p7: FPGA I2C pins SCL/SDA J24/J25  bank 65  1.8V
	# - p21: FMC-HPC I2C
	# - p25: FMC-LPC I2C
	# - p27/8: SFP+ I2C
	# - p40: 1k x 8-bit EEPROM
	# - p42: IIC_MUX_RESET_B level translator (1.8V to 3.3V)
	# - p46: HDMI I2C
	# - p49: I2C multiplexers
	#   TCA9548 8-channel multiplexer
	#     * with reset connected to FPGA
	#     * I2C device address pins A[2:0] 100b
	#     * I2C 7-bit address 1110_100b
	#   PCA9544 4-channel multiplexer
	#     * I2C device address pins A[2:0] 101b
	#     * I2C 7-bit address 1110_101b
	#
	#  Mux  Channel  Device
	#  ---  -------  ------
	#  TCA     0     Si570
	#          1     Port Expander (SYSMON mux address)
	#          2     SFP+ #0
	#          3     SFP+ #1
	#          4     Si5328
	#          5     HDMI
	#          6     System monitor (SYSMON)
	#          7     (unused)
	#
	#  PCA     0     PMBus
	#          1     FMC-HPC
	#          2     FMC-LPC
	#          3     EEPROM
	#
	# Table 1-19 in UG917 has the device I2C 7-bit addresses.
	#
	# The EEPROM I2C 7-bit address is 1010_1xxb
	# (the 2-LSBs of the device address are determined by the 10-bit data address)
	#
	dict set pin i2c_scl  {PACKAGE_PIN J24  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin i2c_sda  {PACKAGE_PIN J25  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# System Monitor (SYSMON)
	# -------------------------------------------------------------------------
	#
	# A design was created containing a SYSMON instance  and the voltage pins
	# did not need assignments  as they were all inferred correctly. The I2C
	# pin assignments were also inferred correctly  but the I/O standard was
	# not. A SYSMON with I2C enabled is needed in a design for the System
	# Controller to monitor voltages and currents.
	#
	# I2C
	dict set pin sysmon_i2c_scl  {PACKAGE_PIN N21  IOSTANDARD LVCMOS18}
	dict set pin sysmon_i2c_sda  {PACKAGE_PIN M21  IOSTANDARD LVCMOS18}

	# -------------------------------------------------------------------------
	# Quad SPI Flash Interface
	# -------------------------------------------------------------------------
	#
	# The UltraScale can be configured in Dual Quad SPI mode  i.e.  two Quad SPI
	# devices can be used to generate an 8-bit configuration source.
	#
	# The AXI Quad SPI controller can implement the 8-bit interface.
	#
	# The STARTUPE3 component contains the interface for the first Quad SPI flash
	# so no pin constraints are required for the first half of the Dual interface.
	#
	# Selects (schematic net QSPI1_CS_B)
	dict set pin qspi1_sel_n {PACKAGE_PIN G26  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	#
	# Data (schematic nets QSPI1_IO[0:3])
	dict set pin qspi1_io(0) {PACKAGE_PIN M20  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin qspi1_io(1) {PACKAGE_PIN L20  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin qspi1_io(2) {PACKAGE_PIN R21  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin qspi1_io(3) {PACKAGE_PIN R22  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Ethernet MDIO Interface
	# -------------------------------------------------------------------------
	#
	# * Marvell PHY (p38 [1])
	# * FPGA pins on Bank 65 HR at 1.8V (p7 [1])
	# * Default interrupt polarity is active low
	#
	dict set pin eth_phy_rst_n {PACKAGE_PIN J23  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_int_n {PACKAGE_PIN K25  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_mdc   {PACKAGE_PIN L25  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_mdio  {PACKAGE_PIN H26  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# Ethernet LVDS Interface
	# -------------------------------------------------------------------------
	#
	# * Marvell PHY (p38 [1])
	# * FPGA pins on Bank 65 HR at 1.8V (p7 [1])
	# * SGMIICLK_P/N has external 100-ohm termination
	# * SGMII_RX_P/N has external 100-ohm termination
	# * Pin I/O standard is not LVDS due to the use of the HR bank
	# * Pin constraints were determined by creating a KCU105 board project,
	#   a new block design, dropping the board-aware "Onboard PHY" ethernet
	#   component onto the canvas, and then opening the "IP Example Design" for
	#   that component. The XDC constraints in that example design provided
	#   the necessary I/O standard: differential HSTL 1.8V.
	#
	dict set pin eth_phy_sgmii_clk_p {PACKAGE_PIN P26  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_sgmii_clk_n {PACKAGE_PIN N26  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_sgmii_rx_p  {PACKAGE_PIN P24  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_sgmii_rx_n  {PACKAGE_PIN P25  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_sgmii_tx_p  {PACKAGE_PIN N24  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	dict set pin eth_phy_sgmii_tx_n  {PACKAGE_PIN M24  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# PCIe Interface
	# -------------------------------------------------------------------------
	#
	# Transceiver REFCLK
	dict set pin pcie_clk_p      {PACKAGE_PIN AB6}
	dict set pin pcie_clk_n      {PACKAGE_PIN AB5}

	# Transmitters
	# p-side
	dict set pin pcie_tx_p(0)    {PACKAGE_PIN AC4}
	dict set pin pcie_tx_p(1)    {PACKAGE_PIN AE4}
	dict set pin pcie_tx_p(2)    {PACKAGE_PIN AG4}
	dict set pin pcie_tx_p(3)    {PACKAGE_PIN AH6}
	dict set pin pcie_tx_p(4)    {PACKAGE_PIN AK6}
	dict set pin pcie_tx_p(5)    {PACKAGE_PIN AL4}
	dict set pin pcie_tx_p(6)    {PACKAGE_PIN AM6}
	dict set pin pcie_tx_p(7)    {PACKAGE_PIN AN4}
	# n-side
	dict set pin pcie_tx_n(0)    {PACKAGE_PIN AC3}
	dict set pin pcie_tx_n(1)    {PACKAGE_PIN AE3}
	dict set pin pcie_tx_n(2)    {PACKAGE_PIN AG3}
	dict set pin pcie_tx_n(3)    {PACKAGE_PIN AH5}
	dict set pin pcie_tx_n(4)    {PACKAGE_PIN AK5}
	dict set pin pcie_tx_n(5)    {PACKAGE_PIN AL3}
	dict set pin pcie_tx_n(6)    {PACKAGE_PIN AM5}
	dict set pin pcie_tx_n(7)    {PACKAGE_PIN AN3}

	# Receivers
	# p-side
	dict set pin pcie_rx_p(0)    {PACKAGE_PIN AB2}
	dict set pin pcie_rx_p(1)    {PACKAGE_PIN AD2}
	dict set pin pcie_rx_p(2)    {PACKAGE_PIN AF2}
	dict set pin pcie_rx_p(3)    {PACKAGE_PIN AH2}
	dict set pin pcie_rx_p(4)    {PACKAGE_PIN AJ4}
	dict set pin pcie_rx_p(5)    {PACKAGE_PIN AK2}
	dict set pin pcie_rx_p(6)    {PACKAGE_PIN AM2}
	dict set pin pcie_rx_p(7)    {PACKAGE_PIN AP2}
	# n-side
	dict set pin pcie_rx_n(0)    {PACKAGE_PIN AB1}
	dict set pin pcie_rx_n(1)    {PACKAGE_PIN AD1}
	dict set pin pcie_rx_n(2)    {PACKAGE_PIN AF1}
	dict set pin pcie_rx_n(3)    {PACKAGE_PIN AH1}
	dict set pin pcie_rx_n(4)    {PACKAGE_PIN AJ3}
	dict set pin pcie_rx_n(5)    {PACKAGE_PIN AK1}
	dict set pin pcie_rx_n(6)    {PACKAGE_PIN AM1}
	dict set pin pcie_rx_n(7)    {PACKAGE_PIN AP1}

	# -------------------------------------------------------------------------
	# SFP+ Interface
	# -------------------------------------------------------------------------
	#
	# Transmitters
	# p-side
	dict set pin sfp_tx_p(0)    {PACKAGE_PIN U4}
	dict set pin sfp_tx_p(1)    {PACKAGE_PIN W4}
	# n-side
	dict set pin sfp_tx_n(0)    {PACKAGE_PIN U3}
	dict set pin sfp_tx_n(1)    {PACKAGE_PIN W3}

	# Receivers
	# p-side
	dict set pin sfp_rx_p(0)    {PACKAGE_PIN T2}
	dict set pin sfp_rx_p(1)    {PACKAGE_PIN V2}
	# n-side
	dict set pin sfp_rx_n(0)    {PACKAGE_PIN T1}
	dict set pin sfp_rx_n(1)    {PACKAGE_PIN V1}

	# -------------------------------------------------------------------------
	# SMA Transceiver Interface
	# -------------------------------------------------------------------------
	#
	# Transceiver REFCLK
	# p-side
	dict set pin sma_clk_p   {PACKAGE_PIN V6}
	# n-side
	dict set pin sma_clk_n   {PACKAGE_PIN V5}

	# Transmitter
	# p-side
	dict set pin sma_tx_p    {PACKAGE_PIN R4}
	# n-side
	dict set pin sma_tx_n    {PACKAGE_PIN R3}

	# Receiver
	# p-side
	dict set pin sma_rx_p    {PACKAGE_PIN P2}
	# n-side
	dict set pin sma_rx_n    {PACKAGE_PIN P1}

	# -------------------------------------------------------------------------
	# FMC-LPC Transceiver Interface
	# -------------------------------------------------------------------------
	#
	# Transceiver REFCLK
	# p-side
	dict set pin fmc_lpc_refclk_p   {PACKAGE_PIN T6}
	# n-side
	dict set pin fmc_lpc_refclk_n   {PACKAGE_PIN T5}

	# Transmitter
	# p-side
	dict set pin fmc_lpc_tx_p       {PACKAGE_PIN AA4}
	# n-side
	dict set pin fmc_lpc_tx_n       {PACKAGE_PIN AA3}

	# Receiver
	# p-side
	dict set pin fmc_lpc_rx_p       {PACKAGE_PIN Y2}
	# n-side
	dict set pin fmc_lpc_rx_n       {PACKAGE_PIN Y1}

	# -------------------------------------------------------------------------
	# FMC-LPC Interface
	# -------------------------------------------------------------------------
	#
	# FMC-LPC connector is on page 25.
	#  - The single-channel transceiver and REFCLK is connected
	#  - LA[00:33] is connected
	#  - CLK0_M2C and CLK1_M2C are connected
	#  - Presence detect is connected
	#  - Power good is not connected (to an FPGA pin)

	# Present (p7  bank 65 HR  1.8V)
	dict set pin fmc_lpc_present_n  {PACKAGE_PIN J26  IOSTANDARD LVCMOS18}

	# Clocks to the FPGA  CLKn_M2C (p6  banks 47+48 HP  1.8V)
	dict set pin fmc_lpc_clkin_p(0) {PACKAGE_PIN AA24  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_lpc_clkin_n(0) {PACKAGE_PIN AA25  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_lpc_clkin_p(1) {PACKAGE_PIN AC31  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_lpc_clkin_n(1) {PACKAGE_PIN AC32  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}

	# LA_P/N-pairs (p6  banks 47+48 HP  1.8V)
	dict set pin fmc_lpc_la_p(0)    {PACKAGE_PIN  W23  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(0)    {PACKAGE_PIN  W24  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(1)    {PACKAGE_PIN  W25  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(1)    {PACKAGE_PIN  Y25  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(2)    {PACKAGE_PIN AA22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(2)    {PACKAGE_PIN AB22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(3)    {PACKAGE_PIN  W28  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(3)    {PACKAGE_PIN  Y28  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(4)    {PACKAGE_PIN  U26  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(4)    {PACKAGE_PIN  U27  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(5)    {PACKAGE_PIN  V27  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(5)    {PACKAGE_PIN  V28  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(6)    {PACKAGE_PIN  V29  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(6)    {PACKAGE_PIN  W29  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(7)    {PACKAGE_PIN  V22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(7)    {PACKAGE_PIN  V23  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(8)    {PACKAGE_PIN  U24  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(8)    {PACKAGE_PIN  U25  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(9)    {PACKAGE_PIN  V26  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(9)    {PACKAGE_PIN  W26  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(10)   {PACKAGE_PIN  T22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(10)   {PACKAGE_PIN  T23  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(11)   {PACKAGE_PIN  V21  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(11)   {PACKAGE_PIN  W21  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(12)   {PACKAGE_PIN AC22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(12)   {PACKAGE_PIN AC23  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(13)   {PACKAGE_PIN AA20  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(13)   {PACKAGE_PIN AB20  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(14)   {PACKAGE_PIN  U21  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(14)   {PACKAGE_PIN  U22  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(15)   {PACKAGE_PIN AB25  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(15)   {PACKAGE_PIN AB26  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(16)   {PACKAGE_PIN AB21  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(16)   {PACKAGE_PIN AC21  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(17)   {PACKAGE_PIN AA32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(17)   {PACKAGE_PIN AB32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(18)   {PACKAGE_PIN AB30  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(18)   {PACKAGE_PIN AB31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(19)   {PACKAGE_PIN AA29  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(19)   {PACKAGE_PIN AB29  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(20)   {PACKAGE_PIN AA34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(20)   {PACKAGE_PIN AB34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(21)   {PACKAGE_PIN AC33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(21)   {PACKAGE_PIN AD33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(22)   {PACKAGE_PIN AC34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(22)   {PACKAGE_PIN AD34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(23)   {PACKAGE_PIN AD30  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(23)   {PACKAGE_PIN AD31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(24)   {PACKAGE_PIN AE32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(24)   {PACKAGE_PIN AF32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(25)   {PACKAGE_PIN AE33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(25)   {PACKAGE_PIN AF34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(26)   {PACKAGE_PIN AF33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(26)   {PACKAGE_PIN AG34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(27)   {PACKAGE_PIN AG31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(27)   {PACKAGE_PIN AG32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(28)   {PACKAGE_PIN  V31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(28)   {PACKAGE_PIN  W31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(29)   {PACKAGE_PIN  U34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(29)   {PACKAGE_PIN  V34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(30)   {PACKAGE_PIN  Y31  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(30)   {PACKAGE_PIN  Y32  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(31)   {PACKAGE_PIN  V33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(31)   {PACKAGE_PIN  W34  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(32)   {PACKAGE_PIN  W30  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(32)   {PACKAGE_PIN  Y30  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_p(33)   {PACKAGE_PIN  W33  IOSTANDARD LVDS}
	dict set pin fmc_lpc_la_n(33)   {PACKAGE_PIN  Y33  IOSTANDARD LVDS}

	# -------------------------------------------------------------------------
	# FMC-HPC Transceiver Interface
	# -------------------------------------------------------------------------
	#
	# Transceiver REFCLKs
	# p-side
	dict set pin fmc_hpc_refclk_p(0)   {PACKAGE_PIN K6}
	dict set pin fmc_hpc_refclk_p(1)   {PACKAGE_PIN H6}
	# n-side
	dict set pin fmc_hpc_refclk_n(0)   {PACKAGE_PIN K5}
	dict set pin fmc_hpc_refclk_n(1)   {PACKAGE_PIN H5}

	# Transmitters
	# p-side
	dict set pin fmc_hpc_tx_p(0)       {PACKAGE_PIN F6}
	dict set pin fmc_hpc_tx_p(1)       {PACKAGE_PIN D6}
	dict set pin fmc_hpc_tx_p(2)       {PACKAGE_PIN C4}
	dict set pin fmc_hpc_tx_p(3)       {PACKAGE_PIN B6}
	dict set pin fmc_hpc_tx_p(4)       {PACKAGE_PIN N4}
	dict set pin fmc_hpc_tx_p(5)       {PACKAGE_PIN J4}
	dict set pin fmc_hpc_tx_p(6)       {PACKAGE_PIN L4}
	dict set pin fmc_hpc_tx_p(7)       {PACKAGE_PIN G4}
	# n-side
	dict set pin fmc_hpc_tx_n(0)       {PACKAGE_PIN F5}
	dict set pin fmc_hpc_tx_n(1)       {PACKAGE_PIN D5}
	dict set pin fmc_hpc_tx_n(2)       {PACKAGE_PIN C3}
	dict set pin fmc_hpc_tx_n(3)       {PACKAGE_PIN B5}
	dict set pin fmc_hpc_tx_n(4)       {PACKAGE_PIN N3}
	dict set pin fmc_hpc_tx_n(5)       {PACKAGE_PIN J3}
	dict set pin fmc_hpc_tx_n(6)       {PACKAGE_PIN L3}
	dict set pin fmc_hpc_tx_n(7)       {PACKAGE_PIN G3}

	# Receivers
	# p-side
	dict set pin fmc_hpc_rx_p(0)       {PACKAGE_PIN E4}
	dict set pin fmc_hpc_rx_p(1)       {PACKAGE_PIN D2}
	dict set pin fmc_hpc_rx_p(2)       {PACKAGE_PIN B2}
	dict set pin fmc_hpc_rx_p(3)       {PACKAGE_PIN A4}
	dict set pin fmc_hpc_rx_p(4)       {PACKAGE_PIN M2}
	dict set pin fmc_hpc_rx_p(5)       {PACKAGE_PIN H2}
	dict set pin fmc_hpc_rx_p(6)       {PACKAGE_PIN K2}
	dict set pin fmc_hpc_rx_p(7)       {PACKAGE_PIN F2}
	# n-side
	dict set pin fmc_hpc_rx_n(0)       {PACKAGE_PIN E3}
	dict set pin fmc_hpc_rx_n(1)       {PACKAGE_PIN D1}
	dict set pin fmc_hpc_rx_n(2)       {PACKAGE_PIN B1}
	dict set pin fmc_hpc_rx_n(3)       {PACKAGE_PIN A3}
	dict set pin fmc_hpc_rx_n(4)       {PACKAGE_PIN M1}
	dict set pin fmc_hpc_rx_n(5)       {PACKAGE_PIN H1}
	dict set pin fmc_hpc_rx_n(6)       {PACKAGE_PIN K1}
	dict set pin fmc_hpc_rx_n(7)       {PACKAGE_PIN F1}

	# -------------------------------------------------------------------------
	# FMC-HPC Interface
	# -------------------------------------------------------------------------
	#
	# FMC-HPC interface
	# - connectors on pages 21 to 23
	# - pin assignments from KCU105_Rev1.0_02292016.xdc
	# - LA_P/N[33:0] used  HA_P/N[23:0] used  HB_P/N[23:0] unused
	# - see the schematic for the clock-capable and global clock pins
	# - FMC HPC I2C interface connects to IIC_MAIN_SCL/SDA on pins J24/J25

	# Power good (p7  bank 65 HR  1.8V)
	dict set pin fmc_hpc_pgood      {PACKAGE_PIN L27  IOSTANDARD LVCMOS18}

	# Present (p7  bank 65 HR  1.8V)
	dict set pin fmc_hpc_present_n  {PACKAGE_PIN H24  IOSTANDARD LVCMOS18}

	# Clocks to the FPGA  CLKn_M2C (p8  banks 66+67 HP  1.8V)
	dict set pin fmc_hpc_clkin_p(0) {PACKAGE_PIN H12  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_hpc_clkin_n(0) {PACKAGE_PIN G12  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_hpc_clkin_p(1) {PACKAGE_PIN E25  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}
	dict set pin fmc_hpc_clkin_n(1) {PACKAGE_PIN D25  IOSTANDARD LVDS  DIFF_TERM_ADV TERM_100}

	# LA_P/N-pairs (p8  banks 66+67 HP  1.8V)
	dict set pin fmc_hpc_la_p(0)    {PACKAGE_PIN H11  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(0)    {PACKAGE_PIN G11  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(1)    {PACKAGE_PIN  G9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(1)    {PACKAGE_PIN  F9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(2)    {PACKAGE_PIN K10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(2)    {PACKAGE_PIN J10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(3)    {PACKAGE_PIN A13  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(3)    {PACKAGE_PIN A12  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(4)    {PACKAGE_PIN L12  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(4)    {PACKAGE_PIN K12  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(5)    {PACKAGE_PIN L13  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(5)    {PACKAGE_PIN K13  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(6)    {PACKAGE_PIN D13  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(6)    {PACKAGE_PIN C13  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(7)    {PACKAGE_PIN  F8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(7)    {PACKAGE_PIN  E8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(8)    {PACKAGE_PIN  J8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(8)    {PACKAGE_PIN  H8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(9)    {PACKAGE_PIN  J9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(9)    {PACKAGE_PIN  H9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(10)   {PACKAGE_PIN  L8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(10)   {PACKAGE_PIN  K8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(11)   {PACKAGE_PIN K11  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(11)   {PACKAGE_PIN J11  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(12)   {PACKAGE_PIN E10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(12)   {PACKAGE_PIN D10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(13)   {PACKAGE_PIN  D9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(13)   {PACKAGE_PIN  C9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(14)   {PACKAGE_PIN B10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(14)   {PACKAGE_PIN A10  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(15)   {PACKAGE_PIN  D8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(15)   {PACKAGE_PIN  C8  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(16)   {PACKAGE_PIN  B9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(16)   {PACKAGE_PIN  A9  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(17)   {PACKAGE_PIN D24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(17)   {PACKAGE_PIN C24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(18)   {PACKAGE_PIN E22  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(18)   {PACKAGE_PIN E23  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(19)   {PACKAGE_PIN C21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(19)   {PACKAGE_PIN C22  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(20)   {PACKAGE_PIN B24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(20)   {PACKAGE_PIN A24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(21)   {PACKAGE_PIN F23  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(21)   {PACKAGE_PIN F24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(22)   {PACKAGE_PIN G24  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(22)   {PACKAGE_PIN F25  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(23)   {PACKAGE_PIN G22  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(23)   {PACKAGE_PIN F22  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(24)   {PACKAGE_PIN E20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(24)   {PACKAGE_PIN E21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(25)   {PACKAGE_PIN D20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(25)   {PACKAGE_PIN D21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(26)   {PACKAGE_PIN G20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(26)   {PACKAGE_PIN F20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(27)   {PACKAGE_PIN H21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(27)   {PACKAGE_PIN G21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(28)   {PACKAGE_PIN B21  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(28)   {PACKAGE_PIN B22  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(29)   {PACKAGE_PIN B20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(29)   {PACKAGE_PIN A20  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(30)   {PACKAGE_PIN C26  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(30)   {PACKAGE_PIN B26  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(31)   {PACKAGE_PIN B25  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(31)   {PACKAGE_PIN A25  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(32)   {PACKAGE_PIN E26  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(32)   {PACKAGE_PIN D26  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_p(33)   {PACKAGE_PIN A27  IOSTANDARD LVDS}
	dict set pin fmc_hpc_la_n(33)   {PACKAGE_PIN A28  IOSTANDARD LVDS}

	# HA_P/N-pairs
	dict set pin fmc_hpc_ha_p(0)    {PACKAGE_PIN G17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(0)    {PACKAGE_PIN G16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(1)    {PACKAGE_PIN E16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(1)    {PACKAGE_PIN D16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(2)    {PACKAGE_PIN H19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(2)    {PACKAGE_PIN H18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(3)    {PACKAGE_PIN G15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(3)    {PACKAGE_PIN G14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(4)    {PACKAGE_PIN G19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(4)    {PACKAGE_PIN F19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(5)    {PACKAGE_PIN J15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(5)    {PACKAGE_PIN J14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(6)    {PACKAGE_PIN L15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(6)    {PACKAGE_PIN K15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(7)    {PACKAGE_PIN L19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(7)    {PACKAGE_PIN L18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(8)    {PACKAGE_PIN K18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(8)    {PACKAGE_PIN K17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(9)    {PACKAGE_PIN F18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(9)    {PACKAGE_PIN F17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(10)   {PACKAGE_PIN H17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(10)   {PACKAGE_PIN H16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(11)   {PACKAGE_PIN J19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(11)   {PACKAGE_PIN J18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(12)   {PACKAGE_PIN K16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(12)   {PACKAGE_PIN J16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(13)   {PACKAGE_PIN B14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(13)   {PACKAGE_PIN A14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(14)   {PACKAGE_PIN F15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(14)   {PACKAGE_PIN F14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(15)   {PACKAGE_PIN D14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(15)   {PACKAGE_PIN C14  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(16)   {PACKAGE_PIN A19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(16)   {PACKAGE_PIN A18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(17)   {PACKAGE_PIN E18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(17)   {PACKAGE_PIN E17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(18)   {PACKAGE_PIN B17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(18)   {PACKAGE_PIN B16  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(19)   {PACKAGE_PIN D19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(19)   {PACKAGE_PIN D18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(20)   {PACKAGE_PIN C19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(20)   {PACKAGE_PIN B19  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(21)   {PACKAGE_PIN E15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(21)   {PACKAGE_PIN D15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(22)   {PACKAGE_PIN C18  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(22)   {PACKAGE_PIN C17  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_p(23)   {PACKAGE_PIN B15  IOSTANDARD LVDS}
	dict set pin fmc_hpc_ha_n(23)   {PACKAGE_PIN A15  IOSTANDARD LVDS}

	# -------------------------------------------------------------------------
	# SMA User Clock and GPIO Interface
	# -------------------------------------------------------------------------
	#
	# The KCU105 schematic pages for the SMA clock and GPIO are:
	#  * p7  GPIO  P/N pins on HR Bank 65 powered from VCC1V8_FPGA
	#  * p8  Clock P/N pins on HP Bank 67 powered from VADJ_1V8_FPGA
	#        the clock is terminated by an external 100-ohm termination
	#  * p36 SMA connectors
	#
	# The SMA clock input is DC-coupled to the SMA connector  so the I/O standard
	# needs to be set appropriately.
	#
	# The Xilinx KCU105 XDC file assigns the I/O standard LVDS to the clock p/n
	# pins  and LVCMOS18 to the GPIO p/n pins. These two standards are not
	# compatible for a loopback connection  i.e.  GPIO output to clock input.
	#
	# UG571 Select I/O Guide  p128:
	#  * LVDS    is for 1.8V HP banks
	#  * LVDS_25 is for 2.5V HR banks
	# So LVDS can be used for the clock  but not for the GPIO.
	#
	# Differential standards supported in 1.8V banks are:
	#  * DIFF_HSTL_I_18  for HR and HP (p85 UG571)
	#  * DIFF_HSTL_II_18 for HR-only   (p86)
	#
	# The UltraScale data sheet (DS892) indicates that a DIFF_HSTL_I_18 output
	# generates a voltage swing from Vol(max) 400mV to Voh(min) 1.4V  so
	# the common mode is 0.9V  with 1V peak-to-peak swing.
	#
	# LVDS common-mode is nominally 1.2V  and the UltraScale data sheet indicates
	# the input common-mode for DC coupled LVDS is Vicm_dc 0.3V to 1.5V  so
	# differential HSTL is within the common-mode range.
	#
	# SMA clock source options:
	# 1) SMA GPIO to SMA Clock with single-ended 1.8V LVCMOS
	#    user_gpio_p -> user_sma_p (global clock input)
	#    A single-ended implementation would not generate current in the
	#    100-ohm termination.
	# 2) SMA GPIO to SMA Clock with differential 1.8V LVCMOS
	#    user_gpio_p/n -> user_sma_p/n (global clock input)
	#    The termination on the SMA clock input would require 1.8V/100 18mA
	#    from the GPIO driver  which is acceptable.
	# 3) SMA GPIO to SMA Clock with differential 1.8V HSTL
	#    user_gpio_p/n -> user_sma_p/n (global clock input)
	#    This standard has lower voltage swing  so lower power dissipation
	#    and higher performance.
	# 4) Same as (3)  but with the clock I/O standard set to LVDS.
	#
	# The receiver needs to use the SMA clock pins  since they connect to
	# a global clock input.
	#
	#dict set pin user_sma_clk_p   {PACKAGE_PIN D23  IOSTANDARD LVDS}
	#dict set pin user_sma_clk_n   {PACKAGE_PIN C23  IOSTANDARD LVDS}

	#dict set pin user_sma_clk_p   {PACKAGE_PIN D23  IOSTANDARD LVCMOS18}
	#dict set pin user_sma_clk_n   {PACKAGE_PIN C23  IOSTANDARD LVCMOS18}

	dict set pin user_sma_gpio_p  {PACKAGE_PIN H27  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}
	dict set pin user_sma_gpio_n  {PACKAGE_PIN G27  IOSTANDARD LVCMOS18  OFFCHIP_TERM NONE}

	dict set pin user_sma_clk_p   {PACKAGE_PIN D23  IOSTANDARD DIFF_HSTL_I_18}
	dict set pin user_sma_clk_n   {PACKAGE_PIN C23  IOSTANDARD DIFF_HSTL_I_18}

	#dict set pin user_sma_gpio_p  {PACKAGE_PIN H27  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}
	#dict set pin user_sma_gpio_n  {PACKAGE_PIN G27  IOSTANDARD DIFF_HSTL_I_18  OFFCHIP_TERM NONE}

	# -------------------------------------------------------------------------
	# DDR4 Memory Interface
	# -------------------------------------------------------------------------
	#
	# The Micron DDR4 data sheet uses the T/C notation for differential P/N.
	#
	# The DDR4 pin assignments are implemented by the DDR4 controller IP XDC file
	# so the following DDR4 pin assignments are optional.
	#
	# The JTAG-to-DDR4 implementaton log:
	#   xilinx_kcu105/hdl/jtag_to_ddr4/vwork/kcu105.runs/impl_1/runme.log
	# demonstrates that these assignments can be made without impacting the design.
	# The I/O standards were not assigned by this script  since the DDR4 controller
	# sets them. The ddr4_reset_n I/O standard was set  since the board file also
	# explicitly set that standard.
	#
	# Reset
	dict set pin ddr4_reset_n  {PACKAGE_PIN AL18  IOSTANDARD LVCMOS12}

	# Clock (address and controls sampled on rising-edge)
	dict set pin ddr4_ck_t     {PACKAGE_PIN AE16}
	dict set pin ddr4_ck_c     {PACKAGE_PIN AE15}

	# Clock enable
	dict set pin ddr4_cke      {PACKAGE_PIN AD15}

	# Activate
	dict set pin ddr4_act_n    {PACKAGE_PIN AH14}

	# On-die termination
	dict set pin ddr4_odt      {PACKAGE_PIN AJ18}

	# Chip select (A[14 15 16] are ddr4_we_n  ddr4_cas_n  ddr4_ras_n)
	dict set pin ddr4_cs_n     {PACKAGE_PIN AL19}

	# Bank group (only bg[0] used for x16 devices)
	dict set pin ddr4_bg       {PACKAGE_PIN AG15}

	# Bank address
	dict set pin ddr4_ba(0)    {PACKAGE_PIN AF17}
	dict set pin ddr4_ba(1)    {PACKAGE_PIN AL15}

	# Address
	dict set pin ddr4_adr(0)   {PACKAGE_PIN AE17}
	dict set pin ddr4_adr(1)   {PACKAGE_PIN AH17}
	dict set pin ddr4_adr(2)   {PACKAGE_PIN AE18}
	dict set pin ddr4_adr(3)   {PACKAGE_PIN AJ15}
	dict set pin ddr4_adr(4)   {PACKAGE_PIN AG16}
	dict set pin ddr4_adr(5)   {PACKAGE_PIN AL17}
	dict set pin ddr4_adr(6)   {PACKAGE_PIN AK18}
	dict set pin ddr4_adr(7)   {PACKAGE_PIN AG17}
	dict set pin ddr4_adr(8)   {PACKAGE_PIN AF18}
	dict set pin ddr4_adr(9)   {PACKAGE_PIN AH19}
	dict set pin ddr4_adr(10)  {PACKAGE_PIN AF15}
	dict set pin ddr4_adr(11)  {PACKAGE_PIN AD19}
	dict set pin ddr4_adr(12)  {PACKAGE_PIN AJ14}
	dict set pin ddr4_adr(13)  {PACKAGE_PIN AG19}
	dict set pin ddr4_adr(14)  {PACKAGE_PIN AD16}
	dict set pin ddr4_adr(15)  {PACKAGE_PIN AG14}
	dict set pin ddr4_adr(16)  {PACKAGE_PIN AF14}

	# Data mask
	dict set pin ddr4_dm_n(0)  {PACKAGE_PIN AD21}
	dict set pin ddr4_dm_n(1)  {PACKAGE_PIN AE25}
	dict set pin ddr4_dm_n(2)  {PACKAGE_PIN AJ21}
	dict set pin ddr4_dm_n(3)  {PACKAGE_PIN AM21}
	dict set pin ddr4_dm_n(4)  {PACKAGE_PIN AH26}
	dict set pin ddr4_dm_n(5)  {PACKAGE_PIN AN26}
	dict set pin ddr4_dm_n(6)  {PACKAGE_PIN AJ29}
	dict set pin ddr4_dm_n(7)  {PACKAGE_PIN AL32}

	# Data strobes
	dict set pin ddr4_dqs_t(0) {PACKAGE_PIN AG21}
	dict set pin ddr4_dqs_t(1) {PACKAGE_PIN AH24}
	dict set pin ddr4_dqs_t(2) {PACKAGE_PIN AJ20}
	dict set pin ddr4_dqs_t(3) {PACKAGE_PIN AP20}
	dict set pin ddr4_dqs_t(4) {PACKAGE_PIN AL27}
	dict set pin ddr4_dqs_t(5) {PACKAGE_PIN AN29}
	dict set pin ddr4_dqs_t(6) {PACKAGE_PIN AH33}
	dict set pin ddr4_dqs_t(7) {PACKAGE_PIN AN34}

	dict set pin ddr4_dqs_c(0) {PACKAGE_PIN AH21}
	dict set pin ddr4_dqs_c(1) {PACKAGE_PIN AJ25}
	dict set pin ddr4_dqs_c(2) {PACKAGE_PIN AK20}
	dict set pin ddr4_dqs_c(3) {PACKAGE_PIN AP21}
	dict set pin ddr4_dqs_c(4) {PACKAGE_PIN AL28}
	dict set pin ddr4_dqs_c(5) {PACKAGE_PIN AP30}
	dict set pin ddr4_dqs_c(6) {PACKAGE_PIN AJ33}
	dict set pin ddr4_dqs_c(7) {PACKAGE_PIN AP34}

	# Data bus
	dict set pin ddr4_dq(0)    {PACKAGE_PIN AE23}
	dict set pin ddr4_dq(1)    {PACKAGE_PIN AG20}
	dict set pin ddr4_dq(2)    {PACKAGE_PIN AF22}
	dict set pin ddr4_dq(3)    {PACKAGE_PIN AF20}
	dict set pin ddr4_dq(4)    {PACKAGE_PIN AE22}
	dict set pin ddr4_dq(5)    {PACKAGE_PIN AD20}
	dict set pin ddr4_dq(6)    {PACKAGE_PIN AG22}
	dict set pin ddr4_dq(7)    {PACKAGE_PIN AE20}
	dict set pin ddr4_dq(8)    {PACKAGE_PIN AJ24}
	dict set pin ddr4_dq(9)    {PACKAGE_PIN AG24}
	dict set pin ddr4_dq(10)   {PACKAGE_PIN AJ23}
	dict set pin ddr4_dq(11)   {PACKAGE_PIN AF23}
	dict set pin ddr4_dq(12)   {PACKAGE_PIN AH23}
	dict set pin ddr4_dq(13)   {PACKAGE_PIN AF24}
	dict set pin ddr4_dq(14)   {PACKAGE_PIN AH22}
	dict set pin ddr4_dq(15)   {PACKAGE_PIN AG25}
	dict set pin ddr4_dq(16)   {PACKAGE_PIN AL22}
	dict set pin ddr4_dq(17)   {PACKAGE_PIN AL25}
	dict set pin ddr4_dq(18)   {PACKAGE_PIN AM20}
	dict set pin ddr4_dq(19)   {PACKAGE_PIN AK23}
	dict set pin ddr4_dq(20)   {PACKAGE_PIN AK22}
	dict set pin ddr4_dq(21)   {PACKAGE_PIN AL24}
	dict set pin ddr4_dq(22)   {PACKAGE_PIN AL20}
	dict set pin ddr4_dq(23)   {PACKAGE_PIN AL23}
	dict set pin ddr4_dq(24)   {PACKAGE_PIN AM24}
	dict set pin ddr4_dq(25)   {PACKAGE_PIN AN23}
	dict set pin ddr4_dq(26)   {PACKAGE_PIN AN24}
	dict set pin ddr4_dq(27)   {PACKAGE_PIN AP23}
	dict set pin ddr4_dq(28)   {PACKAGE_PIN AP25}
	dict set pin ddr4_dq(29)   {PACKAGE_PIN AN22}
	dict set pin ddr4_dq(30)   {PACKAGE_PIN AP24}
	dict set pin ddr4_dq(31)   {PACKAGE_PIN AM22}
	dict set pin ddr4_dq(32)   {PACKAGE_PIN AH28}
	dict set pin ddr4_dq(33)   {PACKAGE_PIN AK26}
	dict set pin ddr4_dq(34)   {PACKAGE_PIN AK28}
	dict set pin ddr4_dq(35)   {PACKAGE_PIN AM27}
	dict set pin ddr4_dq(36)   {PACKAGE_PIN AJ28}
	dict set pin ddr4_dq(37)   {PACKAGE_PIN AH27}
	dict set pin ddr4_dq(38)   {PACKAGE_PIN AK27}
	dict set pin ddr4_dq(39)   {PACKAGE_PIN AM26}
	dict set pin ddr4_dq(40)   {PACKAGE_PIN AL30}
	dict set pin ddr4_dq(41)   {PACKAGE_PIN AP29}
	dict set pin ddr4_dq(42)   {PACKAGE_PIN AM30}
	dict set pin ddr4_dq(43)   {PACKAGE_PIN AN28}
	dict set pin ddr4_dq(44)   {PACKAGE_PIN AL29}
	dict set pin ddr4_dq(45)   {PACKAGE_PIN AP28}
	dict set pin ddr4_dq(46)   {PACKAGE_PIN AM29}
	dict set pin ddr4_dq(47)   {PACKAGE_PIN AN27}
	dict set pin ddr4_dq(48)   {PACKAGE_PIN AH31}
	dict set pin ddr4_dq(49)   {PACKAGE_PIN AH32}
	dict set pin ddr4_dq(50)   {PACKAGE_PIN AJ34}
	dict set pin ddr4_dq(51)   {PACKAGE_PIN AK31}
	dict set pin ddr4_dq(52)   {PACKAGE_PIN AJ31}
	dict set pin ddr4_dq(53)   {PACKAGE_PIN AJ30}
	dict set pin ddr4_dq(54)   {PACKAGE_PIN AH34}
	dict set pin ddr4_dq(55)   {PACKAGE_PIN AK32}
	dict set pin ddr4_dq(56)   {PACKAGE_PIN AN33}
	dict set pin ddr4_dq(57)   {PACKAGE_PIN AP33}
	dict set pin ddr4_dq(58)   {PACKAGE_PIN AM34}
	dict set pin ddr4_dq(59)   {PACKAGE_PIN AP31}
	dict set pin ddr4_dq(60)   {PACKAGE_PIN AM32}
	dict set pin ddr4_dq(61)   {PACKAGE_PIN AN31}
	dict set pin ddr4_dq(62)   {PACKAGE_PIN AL34}
	dict set pin ddr4_dq(63)   {PACKAGE_PIN AN32}

	return $pin
}

# -----------------------------------------------------------------------------
# Apply Pin Constraints
# -----------------------------------------------------------------------------
#
# This procedure takes two arguments:
#
# * 'ports' is a list of top-level pin names  eg.
#
#   tcl> set ports [lsort [concat [get_ports *]]]
#
# * 'pin_constraints' is the constraints dictionary
#
#   tcl> set pin_constraints [get_pin_constraints]
#
#   The dictionary content can be manipulated to rename pins or to modify
#   constraint values (or to add new constraints).
#
proc apply_pin_constraints {ports pin_constraints {unused Pullup}} {

	# Unused pins
	# * unused = Pullup, Pulldown, or Pullnone
	set_property BITSTREAM.CONFIG.UNUSEDPIN $unused [current_design]

	# Loop over the top-level ports list
	foreach port $ports {

		# Convert port name (with square brackets) to pin name
		# * Replace square brackets with paranthesis
		set pin [string map {\[ ( \] )} $port]

#		puts "pins.tcl: port = $port"

		# Check that the pin name exists in the dictionary
		# * Top-level port names must match the dictionary names
		if {![dict exists $pin_constraints $pin]} {
			error "Error: Invalid top-level port name $port!"
		}

		# Apply the pin constraints
		set constraints [dict get $pin_constraints $pin]
		dict for {key val} $constraints {

			# Print the package pin
			if {[string equal $key "PACKAGE_PIN"] == 1} {
				puts "pins.tcl: $port $val"
			}

			# Execute the Vivado constraint
			set_property $key $val $port
#			puts "$key $val $port"
		}
	}
	return
}
