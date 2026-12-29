# -----------------------------------------------------------------------------
# build.tcl
#
# 12/24/2026 D. W. Hawkins (David.W.Hawkins@jpl.nasa.gov)
#
# AMD/Xilinx Vivado GUI/batch project build script.
#
# -----------------------------------------------------------------------------

# Vivado 2024.1 has version 0.3.3
package require yaml

# -----------------------------------------------------------------------------
# Vivado utilities script
# -----------------------------------------------------------------------------
#
set repo [file normalize [exec git rev-parse --show-toplevel]]
source $repo/scripts/vivado/vivado.tcl

# -----------------------------------------------------------------------------
# Board and Design Names
# -----------------------------------------------------------------------------
#
set board  kcu105
set design pg047_sgmii_ddr4
set part   xcku040-ffva1156-2-e

# Change to the build directory so the script can be sourced from anywhere
cd $repo/boards/xilinx/kcu105/${design}/vivado

# =============================================================================
# Design Variants
# =============================================================================
#
# The variant key is used to create the build directory, eg., build/<kay>
set variants [list \
	an0 [list \
		ENABLE_AN 0 \
	] \
	an1 [list \
		ENABLE_AN 1 \
	] \
]

set skip_synth 0
if {[info exists ::env(SKIP_SYNTH)] && $::env(SKIP_SYNTH)} {
	set skip_synth 1
}

# =============================================================================
# Synthesis / Export loop
# =============================================================================
#
# Start time for all
set t_start_all [clock clicks -milliseconds]

# Variants loop
dict for {id variant} $variants {

	puts "[string repeat = 80]"
	puts "Starting build for variant = $id (skip_synth = $skip_synth)"
	puts "[string repeat - 80]"

	# Time each loop
	set t_start [clock clicks -milliseconds]

	# Create a build directory per variant
	# * The 'build' parameter is also used below (for reports)
	set build build/${id}

	# Vivado project parameters
	set params [dict create]
	dict set params BOARD        $board
	dict set params DESIGN       $design
	dict set params BUILD        $build
	dict set params PART         $part
	dict set params VARIANT      $variant
	dict set params EXPORT_SIM   1

	# Build directory exists action
	# * Delete the build directory if it exists
	dict set params BUILD_EXISTS "delete"

	# HDL source list
	set sources [list \
		$repo/cores/ethernet_1g/axil_mdio_master/rtl/axil_mdio_master.sv      \
		$repo/cores/ethernet_1g/axis_gmii_bridge/rtl/axis_gmii_bridge_regs.sv \
		$repo/cores/ethernet_1g/axis_gmii_bridge/rtl/axis_to_gmii_tx.sv       \
		$repo/cores/ethernet_1g/axis_gmii_bridge/rtl/gmii_to_axis_rx.sv       \
		$repo/cores/ethernet_1g/axis_gmii_bridge/rtl/axis_gmii_bridge.sv      \
		$repo/cores/ethernet_1g/axis_sgmii_bridge/rtl/axis_sgmii_bridge.sv    \
		$repo/cores/ethernet_1g/axis_tunnel_framer/rtl/axis_tunnel_pkg.sv     \
		$repo/cores/ethernet_1g/axis_tunnel_framer/rtl/axis_tunnel_framer.sv  \
		$repo/cores/ethernet_1g/axis_axi4_bridge/rtl/axis_axi4_master.sv      \
		$repo/cores/ethernet_1g/axis_axi4_bridge/rtl/axis_axi4_slave.sv       \
		$repo/cores/ethernet_1g/axis_axi4_bridge/rtl/axis_axi4_bridge.sv      \
		$repo/boards/xilinx/kcu105/${design}/rtl/${board}.sv                  \
	]
	dict set params SOURCES $sources

	# HDL generics list
	set generics [list \
		ENABLE_AN=[dict get $variant ENABLE_AN] \
	]
	dict set params GENERICS $generics

	# Constraints list
	set constraints [list \
		constraints.tcl \
	]
	dict set params CONSTRAINTS $constraints

	# Catalog IP instance Tcl script (only instantiate the IP matching ENABLE_AN)
	if {[dict get $variant ENABLE_AN]} {
		dict set params IP_CORES [list \
			$repo/boards/xilinx/kcu105/pg047_sgmii_an/ip/gen_ip.tcl \
		]
	} else {
		dict set params IP_CORES [list \
			$repo/boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/gen_ip.tcl \
		]
	}

	# Block design Tcl scripts
	dict set params BLOCK_DESIGNS [list \
		system_bd.tcl \
	]

	# Create the Vivado project & export simulation files
	vivado_create_project $params

	# Update the variant dictionary with any useful info
	# and write a variant YAML file to the build directory
	dict set variant REPO   $repo
	dict set variant DESIGN $design

	set filename $build/design.yml
	set fd [open $filename w+]
	puts $fd [::yaml::dict2yaml $variant 2 80]
	close $fd

	if {$skip_synth} {
		puts "SKIP_SYNTH=1: Skipping synthesis/implementation for variant = $id"
		close_project
		continue
	}

	# -------------------------------------------------------------------------
	# Generate the bitstream
	# -------------------------------------------------------------------------
	#
	launch_runs impl_1 -to_step write_bitstream -jobs 4

	# -------------------------------------------------------------------------
	# Wait for completion
	# -------------------------------------------------------------------------
	#
	# Wait for write bitstream to complete
	# - The wait command generates a dialog window that indicates it is
	#   waiting, along with (numerous) redundant Tcl console messages
	# - Tcl commands cannot be executed during the wait
	wait_on_runs impl_1

	# Elapsed time
	set t_end [clock clicks -milliseconds]
	set t_elapsed [expr {($t_end - $t_start)/60000.0}]
	set elapsed_time [format "%.3f minutes" $t_elapsed]
	puts "Elapsed time: $elapsed_time"
	dict set params ELAPSED_TIME $elapsed_time

	# -------------------------------------------------------------------------
	# Build status file
	# -------------------------------------------------------------------------
	#
	# Create a readme with the Vivado version and build timestamp
	set filename $build/readme_vivado.txt
	vivado_write_build_readme $params $filename

	# -------------------------------------------------------------------------
	# Close project
	# -------------------------------------------------------------------------
	#
	# Use the 'Recent Projects' list to open any of the designs
	close_project
}

# Elapsed time
set t_end [clock clicks -milliseconds]
set t_elapsed [expr {($t_end - $t_start_all)/60000.0}]
set elapsed_time [format "%.3f minutes" $t_elapsed]
puts "Total elapsed time: $elapsed_time"

# Copy the Vivado log file to the build area
set filename [file normalize $::env(APPDATA)]/Xilinx/Vivado/vivado.log
if {[file exists $filename]} {
	# Overwrite any existing file
	file copy -force $filename build
}

puts "---------------------------------"
puts "All done!"
puts "---------------------------------"

# 12/25/2026:
# Elapsed time: 15.186 minutes
# Elapsed time: 17.579 minutes
# Total elapsed time: 32.789 minutes
