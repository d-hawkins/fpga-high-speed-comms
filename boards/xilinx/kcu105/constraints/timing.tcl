# -----------------------------------------------------------------------------
# timing.tcl
#
# 12/23/2026 D. W. Hawkins (dwh@caltech.edu)
#
# Xilinx Kintex UltraScale KCU105 timing constraints file.
#
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Apply Clock Constraints
# -----------------------------------------------------------------------------
#
# This procedure assigns clock constraints. Each clock has a default
# frequency constraints that can be overridden using the dictionary
# argument.
#
#    Clock Name                  Value
#    ------------------          ------------------------------
#    user_sma_frequency          User SMA clock frequency in Hz
#    si570_frequency             Si570 frequency in Hz
#    si5328_frequency            Si5324 frequency in Hz
#    pcie_frequency              PCIe frequency in Hz
#    fmc_lpc_refclk_frequency    FMC-LPC frequency in Hz
#    fmc_hpc_refclkX_frequency   FMC-HPC frequency in Hz (X = 0, 1)
#    fmc_lpc_clkinX_frequency    FMC-LPC frequency in Hz (X = 0, 1)
#    fmc_hpc_clkinX_frequency    FMC-HPC frequency in Hz (X = 0, 1)
#
proc apply_clock_constraints {clock_constraints} {

	# -------------------------------------------------------------------------
	# Fixed Frequency Clocks
	# -------------------------------------------------------------------------
	#
	# DDR controller, eg., xilinx.com:ip:ddr4:2.2
	set ddr_ip [get_property -quiet IPDEF [get_ips -quiet *ddr*]]
	if {[string length $ddr_ip]} {
		puts "timing.tcl: DDR controller $ddr_ip"

		# The DDR creates a clock constraint for a differential input clock
		set obj [get_clocks -quiet clk_300mhz_p]
		if {[llength $obj]} {
			set ddr_clk_constrained 1
			puts "timing.tcl: DDR clock is constrained"
		} else {
			puts "timing.tcl: DDR clock is not constrained"
		}
	}

	# 300MHz clock
	# * create a clock constraint if there is no DDR controller and
	#   the clock is used by the design
	if {[string length $ddr_ip] == 0} {
		set port [get_ports -quiet clk_300mhz_p]
		if {[llength $port]} {
			puts "timing.tcl: Create clk_300mhz clock constraint"
			create_clock -period 3.333 -name clk_300mhz -add $port

			# Create separate groups for the 300MHz and generated clocks
			set_clock_groups -group [get_clocks clk_300mhz] -asynchronous
			set_clock_groups -group \
				[get_clocks -filter {MASTER_CLOCK==clk_300mhz}] -asynchronous
		}
	}

	# 125MHz clock
	set port [get_ports -quiet clk_125mhz_p]
	if {[llength $port]} {
		puts "timing.tcl: Create clk_125mhz clock constraint"
		create_clock -period 8.000 -name clk_125mhz -add $port
		set_clock_groups -group \
			[get_clocks clk_125mhz -include_generated_clocks] -asynchronous
	}

	# 90MHz EMCCLK clock
	set port [get_ports -quiet clk_90mhz]
	if {[llength $port]} {
		puts "timing.tcl: Create clk_90mhz clock constraint"
		# EMCCLK does not use a global clock pin
		set_property CLOCK_DEDICATED_ROUTE FALSE \
			[get_nets clk_90mhz_IBUF_inst/O]
		create_clock -period 11.111 -name clk_90mhz -add $port
		set_clock_groups -group \
			[get_clocks clk_90mhz -include_generated_clocks] -asynchronous
	}

	# -------------------------------------------------------------------------
	# CFGMCLK 50MHz internal oscillator
	# -------------------------------------------------------------------------
	#
	set port [get_pins -quiet */CFGMCLK]
	if {[llength $port]} {
		puts "timing.tcl: Create cfg_mclk clock constraint"
		create_clock -period 20.000 -name clk_50mhz $port
		set_clock_groups -group \
			[get_clocks clk_50mhz -include_generated_clocks] -asynchronous
	}

	# -------------------------------------------------------------------------
	# SMA Clock
	# -------------------------------------------------------------------------
	#
	# 100MHz SMA clock
	set port [get_ports -quiet user_sma_clk_p]
	if {[llength $port]} {
		puts "timing.tcl: Create clk_sma clock constraint"
		# Default frequency (in Hz)
		set freq 100000000
		# User-override
		set key user_sma_frequency
		if {[dict exists $clock_constraints $key]} {
			set freq [dict get $clock_constraints $key]
		}
		# Period in nanoseconds
		set period [format "%.3f" [expr {1.0e9/double($freq)}]]
		#
		# Clock constraint
		create_clock -period $period -name user_sma_clk -add $port
		set_clock_groups -group \
			[get_clocks user_sma_clk -include_generated_clocks] -asynchronous
	}

	# -------------------------------------------------------------------------
	# On-board REFCLK
	# -------------------------------------------------------------------------
	#
	# Si570 programmable clock
	set port [get_ports -quiet si570_refclk_p]
	if {[llength $port]} {
		puts "timing.tcl: Create Si570 clock constraint"
		# Default frequency (in Hz)
		set freq 156250000
		# User-override
		set key si570_frequency
		if {[dict exists $clock_constraints $key]} {
			set freq [dict get $clock_constraints $key]
		}
		# Period in nanoseconds
		set period [format "%.3f" [expr {1.0e9/double($freq)}]]
		#
		# Clock constraint
		create_clock -period $period -name si570_refclk -add $port
		set_clock_groups -group \
			[get_clocks si570_refclk -include_generated_clocks] -asynchronous
	}

	# Si5328 programmed for 163.0MHz clock
	set port [get_ports -quiet si5328_refclk_p]
	if {[llength $port]} {
		puts "timing.tcl: Create Si5328 clock constraint"
		# Default frequency (in Hz)
		set freq 163000000
		# User-override
		set key si5328_frequency
		if {[dict exists $clock_constraints $key]} {
			set freq [dict get $clock_constraints $key]
		}
		# Period in nanoseconds
		set period [format "%.3f" [expr {1.0e9/double($freq)}]]
		#
		# Clock constraint
		create_clock -period $period -name si5328_refclk -add $port
		set_clock_groups -group \
			[get_clocks si5328_refclk -include_generated_clocks] -asynchronous
	}

	# -------------------------------------------------------------------------
	# PCIe 100MHz clock
	# -------------------------------------------------------------------------
	#
	# PCIe 100MHz clock
	set port [get_ports -quiet pcie_clk_p]
	if {[llength $port]} {
		puts "timing.tcl: Create PCIe 100MHz clock constraint"
		# Default frequency (in Hz)
		set freq 100000000
		# User-override
		set key pcie_frequency
		if {[dict exists $clock_constraints $key]} {
			set freq [dict get $clock_constraints $key]
		}
		# Period in nanoseconds
		set period [format "%.3f" [expr {1.0e9/double($freq)}]]
		#
		# Clock constraint
		create_clock -period $period -name pcie_clk -add $port
		set_clock_groups -group \
			[get_clocks pcie_clk -include_generated_clocks] -asynchronous
	}

	# -------------------------------------------------------------------------
	# FMC clocks
	# -------------------------------------------------------------------------
	#
	# FMC-LPC REFCLK (156.25MHz default)
	set port [get_ports -quiet "fmc_lpc_refclk_p"]
	if {[llength $port]} {
		puts "timing.tcl: Create FMC-LPC REFCLK clock constraint"
		# Default frequency (in Hz)
		set freq 100000000
		# User-override
		set key fmc_lpc_refclk_frequency
		if {[dict exists $clock_constraints $key]} {
			set freq [dict get $clock_constraints $key]
		}
		# Period in nanoseconds
		set period [format "%.3f" [expr {1.0e9/double($freq)}]]
		#
		# Clock constraint
		create_clock -period $period -name fmc_lpc_refclk -add $port
		set_clock_groups -group \
			[get_clocks fmc_lpc_refclk -include_generated_clocks] -asynchronous
	}

	# FMC-LPC clocks (156.25MHz default)
	for {set i 0} {$i < 2} {incr i} {
		set port [get_ports -quiet "fmc_lpc_clkin_p[$i]"]
		if {[llength $port]} {
			puts "timing.tcl: Create FMC-LPC CLKIN clock constraint"
			# Default frequency (in Hz)
			set freq 156250000
			# User-override
			set key fmc_lpc_clkin${i}_frequency
			if {[dict exists $clock_constraints $key]} {
				set freq [dict get $clock_constraints $key]
			}
			# Period in nanoseconds
			set period [format "%.3f" [expr {1.0e9/double($freq)}]]
			#
			# Clock constraint
			create_clock -period $period -name fmc_lpc_clkin$i -add $port
			set_clock_groups -group \
				[get_clocks fmc_lpc_clkin$i -include_generated_clocks] -asynchronous
		}
	}

	# FMC-HPC REFCLKs (156.25MHz default)
	for {set i 0} {$i < 2} {incr i} {
		set port [get_ports -quiet "fmc_hpc_refclk_p[$i]"]
		if {[llength $port]} {
			puts "timing.tcl: Create FMC-HPC REFCLK clock constraint"
			# Default frequency (in Hz)
			set freq 156250000
			# User-override
			set key fmc_hpc_refclk${i}_frequency
			if {[dict exists $clock_constraints $key]} {
				set freq [dict get $clock_constraints $key]
			}
			# Period in nanoseconds
			set period [format "%.3f" [expr {1.0e9/double($freq)}]]
			#
			# Clock constraint
			create_clock -period $period -name fmc_hpc_refclk$i -add $port
			set_clock_groups -group \
				[get_clocks fmc_hpc_refclk$i -include_generated_clocks] -asynchronous
		}
	}

	# FMC-HPC clocks (156.25MHz default)
	for {set i 0} {$i < 2} {incr i} {
		set port [get_ports -quiet "fmc_hpc_clkin_p[$i]"]
		if {[llength $port]} {
			puts "timing.tcl: Create FMC-HPC CLKIN clock constraint"
			# Default frequency (in Hz)
			set freq 156250000
			# User-override
			set key fmc_hpc_clkin${i}_frequency
			if {[dict exists $clock_constraints $key]} {
				set freq [dict get $clock_constraints $key]
			}
			# Period in nanoseconds
			set period [format "%.3f" [expr {1.0e9/double($freq)}]]
			#
			# Clock constraint
			create_clock -period $period -name fmc_hpc_clkin$i -add $port
			set_clock_groups -group \
				[get_clocks fmc_hpc_clkin$i -include_generated_clocks] -asynchronous
		}
	}
	return
}

# -----------------------------------------------------------------------------
# Apply False Paths to Inputs
# -----------------------------------------------------------------------------
#
# Example usage for an asynchronous input ports list:
#
#    set names [list \
#       cpu_reset {sw[*]} {pb[*]} uart_rx \
#    ]
#    apply_false_paths_inputs $names
#
proc apply_false_paths_inputs {names} {

	# False path and dummy output delays
	foreach name $names {
		set ports [get_ports -quiet $name]
		set len [llength $ports]
		for {set i 0} {$i < $len} {incr i} {
			set port [lindex $ports $i]
			set port_name [get_property NAME $port]

			# Find the clock source for the input
			set path [get_timing_paths -quiet -from $port]
			set clk [get_property -quiet ENDPOINT_CLOCK $path]

			# Input delay constraints
			# (to suppress the Vivado warning that they are missing)
			if {[llength $clk]} {
				puts "timing.tcl: $port_name clk = $clk"

				# False path
				set_false_path -from $port

				# Input delay constraints
				set_input_delay -clock $clk -min -add_delay 1.000 $port
				set_input_delay -clock $clk -max -add_delay 2.000 $port
			}
		}
	}
	return
}

# -----------------------------------------------------------------------------
# Apply False Paths to Outputs
# -----------------------------------------------------------------------------
#
# Example usage for an asynchronous output ports list:
#
#   set names [list \
#       {led[*]} ddr4_reset_n uart_tx \
#   ]
#   apply_false_paths_outputs $names
#
proc apply_false_paths_outputs {names} {

	# False path and dummy input delays
	foreach name $names {
		set ports [get_ports -quiet $name]
		set len [llength $ports]
		for {set i 0} {$i < $len} {incr i} {
			set port [lindex $ports $i]
			set port_name [get_property NAME $port]

			# Find the clock source for the output
			set path [get_timing_paths -quiet -to $port]
			set clk [get_property -quiet STARTPOINT_CLOCK $path]

			# Output delay constraints
			# (to suppress the Vivado warning that they are missing)
			if {[llength $clk]} {
				puts "timing.tcl: $port_name clk = $clk"

				# False path
				set_false_path -to $port

				# Output delay constraints
				set_output_delay -clock $clk -min -add_delay 1.000 $port
				set_output_delay -clock $clk -max -add_delay 2.000 $port
			}
		}
	}
	return
}

# -----------------------------------------------------------------------------
# Check Debug Hub Clock
# -----------------------------------------------------------------------------
#
# The parameters C_CLK_INPUT_FREQ_HZ and C_ENABLE_CLK_DIVIDER determine the
# debug clock implementation. If C_ENABLE_CLK_DIVIDER is false, then the
# value of C_CLK_INPUT_FREQ_HZ is ignored, and a 100MHz clock on the
# debug hub clock input is required. This procedure checks the debug hub
# clock period is 10ns.
#
proc check_debug_hub_clock {{exp_period 10.0}} {
	# Confirm the design uses the debug hub
	set hub [get_debug_cores dbg_hub]
	if {[llength $hub] == 0} {
		error "Error: Debug hub not found!"
	}
	set divider [get_property C_ENABLE_CLK_DIVIDER [get_debug_cores dbg_hub]]
	if {![string eq $divider false]} {
		error "Error: Debug hub C_ENABLE_CLK_DIVIDER should be false!"
	}

	# Get the clock
	set clk [get_clocks -of [get_pins dbg_hub/clk]]

	# Get the (actual) clock period
	set act_period [get_property PERIOD $clk]
	puts "timing.tcl: dbg_hub/clk actual   period = $act_period ns"
	puts "timing.tcl: dbg_hub/clk expected period = $exp_period ns"

	# Confirm the actual = expected +/- 0.001
	set err [expr {abs($act_period-$exp_period)*1000}]
	if {$err > 1.0} {
		error "Error: Debug hub clock period mismatch!"
	}
	return
}


