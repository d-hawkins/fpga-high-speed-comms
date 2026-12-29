# -----------------------------------------------------------------------------
# constraints.tcl
#
# 12/23/2026 D. W. Hawkins (dwh@caltech.edu)
#
# Xilinx Kintex UltraScale KCU105 constraints.
#
# -----------------------------------------------------------------------------

# Messages are written to build/vivado/kcu105.runs/impl_1/runme.log
puts "constraints.tcl: [string repeat = 80]"
puts "constraints.tcl: Running the constraints file!"

# ACTIVE_STEP = init_design
if {[info exists ACTIVE_STEP]} {
	puts "constraints.tcl: ACTIVE_STEP = $ACTIVE_STEP"
}

# -----------------------------------------------------------------------------
# Constraints Procedures
# -----------------------------------------------------------------------------
#
# The unmanaged constraint is marked for use in "Implementation".
#  * puts [file normalize [info script]]
#    ends with vivado/build/kcu105.runs/impl_1/kcu105.tcl
#  * puts [pwd]
#    ends with vivado/build/kcu105.runs/impl_1/
#
# set REPO [file normalize [exec git rev-parse --show-toplevel]]
#
# Extract the path to the project directory
set repo [file normalize [exec git rev-parse --show-toplevel]]

# Read the device constraints procedures
set filename $repo/boards/xilinx/kcu105/constraints/device.tcl
if {![file exists $filename]} {
	error "Error: KCU105 device constraints script not found!"
}
source $filename

# Read the pin constraints procedures
set filename $repo/boards/xilinx/kcu105/constraints/pins.tcl
if {![file exists $filename]} {
	error "Error: KCU105 pin constraints script not found!"
}
source $filename

# Read the timing constraints procedures
set filename $repo/boards/xilinx/kcu105/constraints/timing.tcl
if {![file exists $filename]} {
	error "Error: KCU105 timing constraints script not found!"
}
source $filename

# -----------------------------------------------------------------------------
# Project-specific Constraints
# -----------------------------------------------------------------------------
#
# -----------------------------------------------------------------------------
# Device Constraints
# -----------------------------------------------------------------------------
#
# Apply default device constraints
apply_device_constraints

# -----------------------------------------------------------------------------
# Pin Constraints
# -----------------------------------------------------------------------------
#
# Ports used in the design
set ports [lsort [concat [get_ports *]]]

# Default pin constraints
set pin_constraints [get_pin_constraints]

# Apply pin constraints
apply_pin_constraints $ports $pin_constraints

# -----------------------------------------------------------------------------
# Timing Constraints
# -----------------------------------------------------------------------------
#
# Apply clock constraints
# * The SGMII clocks are auto-constrained by the PG047 core
set clock_constraints [dict create]
apply_clock_constraints $clock_constraints

# Asynchronous inputs
# * Include SGMII TX to clear 'Ports with no output delay' warning
set async_inputs [list \
	cpu_reset          \
	{sw[*]}            \
	{pb[*]}            \
	uart_rx            \
	eth_phy_int_n      \
	eth_phy_mdio       \
	eth_phy_sgmii_rx_p \
	eth_phy_sgmii_rx_n \
]
apply_false_paths_inputs $async_inputs

# Asynchronous outputs
# * Include SGMII RX to clear 'Ports with no input delay' warning
set async_outputs [list \
	{led[*]}           \
	uart_tx            \
	eth_phy_rst_n      \
	eth_phy_mdc        \
	eth_phy_mdio       \
	eth_phy_sgmii_tx_p \
	eth_phy_sgmii_tx_n \
	ddr4_reset_n       \
]
apply_false_paths_outputs $async_outputs

# Confirm the debug hub clocking
#check_debug_hub_clock 10.0

# =============================================================================
# Floorplan Constraints
# =============================================================================
#
# -----------------------------------------------------------------------------
# Place PG047 Calibration Cascade (ODELAYE3 + IDELAYE3) in Bank 65
# -----------------------------------------------------------------------------
#
# Without location constraints, the calibration IDELAY and ODELAY were placed
# on the top-left of the die. Move them next to the SGMII pins, i.e., close
# to BITSLICE_RX_TX_X1Y80+81 (which are in-use by the SGMII interface).
# The following places the IDELAY and ODELAY in the BITSLICE next to the SGMII
# clock input differential receiver.
#
set_property LOC BITSLICE_RX_TX_X1Y79 \
	[get_cells -hier -filter {NAME =~ *lvds_transceiver_mw*/idelay_cal}]
set_property LOC BITSLICE_RX_TX_X1Y79 \
	[get_cells -hier -filter {NAME =~ *lvds_transceiver_mw*/odelay_cal}]

# -----------------------------------------------------------------------------
# AXIS-to-SGMII Bridge PBlock
# -----------------------------------------------------------------------------
#
# Create the PBlock
create_pblock pb_axis_sgmii

# Add the AXIS-to-SGMII Bridge instance u7
add_cells_to_pblock [get_pblocks pb_axis_sgmii] [get_cells -quiet [list u7]]

if {0} {

	# FIFO_DEPTH = 2048
	# -----------------

	# Hand-drawn boundary after non-PBlock run (quarter of a clock region)
	resize_pblock [get_pblocks pb_axis_sgmii] -add { \
		SLICE_X49Y90:SLICE_X61Y119  \
		DSP48E2_X8Y36:DSP48E2_X9Y47 \
		IOB_X1Y78:IOB_X1Y103        \
		RAMB18_X6Y36:RAMB18_X6Y47   \
		RAMB36_X6Y18:RAMB36_X6Y23   \
	}

} else {

	# FIFO_DEPTH = 32768
	# ------------------
	#
	# The utilization report indicates 26 BRAMs are required. There are 3
	# columns of 12 BRAMs per clock region (36), so a single clock region
	# should have been sufficient, but it was not, so two were allocated.
	#
	# Highlight the BRAM in the design using:
	#
	# highlight_objects -color yellow [get_cells -hierarchical -filter {PRIMITIVE_GROUP == BMEM || PRIMITIVE_GROUP == BLOCKRAM}]
	#
	# The BRAM was placed in 2 x 13 BRAM columns. It was then noticed that
	# the clock regions on the right side of the KCU105 die only have
	# 2 columns of BRAM, whereas the left side has 3 columns.
	#
	# Given that only two extra BRAMs in the second clock region are
	# required, the block was changed to 1.5 regions.
	#

	# 2 clock regions
#	resize_pblock [get_pblocks pb_axis_sgmii] -add \
#		CLOCKREGION_X2Y0:CLOCKREGION_X2Y1

	# 1.5 clock regions
	resize_pblock [get_pblocks pb_axis_sgmii] -add { \
		SLICE_X49Y60:SLICE_X75Y149   \
		DSP48E2_X8Y24:DSP48E2_X13Y59 \
		IOB_X1Y52:IOB_X1Y129         \
		RAMB18_X6Y24:RAMB18_X7Y59    \
		RAMB36_X6Y12:RAMB36_X7Y29    \
	}

}

# Place all logic within the PBlock
set_property IS_SOFT FALSE [get_pblocks pb_axis_sgmii]

# Allow routing outside the PBlock
set_property CONTAIN_ROUTING FALSE [get_pblocks pb_axis_sgmii]

# (Optional) Exclude other logic from being placed inside this Pblock
# - This was done in the example design for to separate the bridge logic
#   from the debug and AXI logic when viewed using the "Device" view
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pb_axis_sgmii]
