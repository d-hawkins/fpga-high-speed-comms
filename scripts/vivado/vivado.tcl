# -----------------------------------------------------------------------------
# vivado.tcl
#
# 12/24/2026 D. W. Hawkins (dwh@caltech.edu)
#
# Vivado project utilities.
#
# -----------------------------------------------------------------------------

# =============================================================================
# Project
# =============================================================================
#
# -----------------------------------------------------------------------------
# Tool Check
# -----------------------------------------------------------------------------
#
proc vivado_tool_check {} {
	set toolname [file rootname [file tail [info nameofexecutable]]]
	if {![string equal $toolname "vivado"]} {
		error "Error: unexpected tool name '$toolname'!"
	}
	return
}

# -----------------------------------------------------------------------------
# Version
# -----------------------------------------------------------------------------
#
proc vivado_version {} {
	return [version -short]
}

# -----------------------------------------------------------------------------
# Version Year
# -----------------------------------------------------------------------------
#
proc vivado_version_year {} {
	return [lindex [split [version -short] .] 0]
}

# -----------------------------------------------------------------------------
# Version Minimum Check
# -----------------------------------------------------------------------------
#
proc vivado_version_minimum {version} {
	set toolversion [vivado_version]
	if {$toolversion < $version} {
		puts "Sorry, this project requires Vivado $version or newer!"
		return
	}
	return
}

# -----------------------------------------------------------------------------
# Vivado project/timestamp status file
# -----------------------------------------------------------------------------
#
proc vivado_write_build_readme {params filename} {

	# Create a readme with the Vivado version and build timestamp
	set fd [open $filename w+]
	puts $fd "Vivado Version: [version -short]"
	set timestamp [clock format [clock seconds] -format "%m-%d-%Y %H:%M:%S"]
	puts $fd "Build Timestamp: $timestamp"
	puts $fd "Design Parameters:"

	# Add the design parameters
	dict for {key value} $params {
		puts $fd "$key: $value"
	}
	close $fd
	return
}

# -----------------------------------------------------------------------------
# Vivado project
# -----------------------------------------------------------------------------
#
# Dictionary parameters
#
#  Key             Description
#  -----           -----------
#  BOARD           Board FPGA name, eg., kcu105
#  DESIGN          Design name, eg., blinky_leds
#  PART            Vivado FPGA part number
#  BUILD           Build directory, eg., build/vivado
#  VARIANT         Design variant dictionary (for use by IP and BDs)
#  SOURCES         List of source files
#  GENERICS        List of HDL generics/parameters
#  CONSTRAINTS     List of constraints files
#  IP_REPO_PATHS   List of IP repo paths
#  IP_CORES        List of IP core instance Tcl scripts
#  BLOCK_DESIGNS   List of block design Tcl scripts
#  EXPORT_SIM      Export simulation scripts (1 = export questa & xsim)
#
proc vivado_create_project {params} {

	# Build directory
	set build [dict get $params BUILD]

	# Project settings
	set board [dict get $params BOARD]
	set part  [dict get $params PART]

	# Create project
	# * project commands; create_project, get_projects, current_project
	create_project $board $build -part $part -force

	# Set project properties
	# * use 'report_property -all $obj' to see all properties
	# * the default library is 'xil_defaultlib'
	set obj [get_projects $board]

	# Change source management from 'All'
	set_property source_mgmt_mode None $obj

	# Check for a board file
	# Eg., Xilinx KCU105 board file (needed for the DDR configuration)
	# * Vivado 2025.2 uses version 1.8
	# * Vivado 2024.1 uses version 1.8
	# * Vivado 2023.2 uses version 1.8
	# * Vivado 2020.2 uses version 1.7
	# * Vivado 2019.2 uses version 1.6
	# * Vivado 2018.3 uses version 1.5
	set board_part [get_board_parts -quiet -latest_file_version *${board}*]
	if {[llength $board_part]} {
		set_property -name board_part -value $board_part -objects $obj
	}

	# -------------------------------------------------------------------------
	# IP Repo Paths
	# -------------------------------------------------------------------------
	#
	if {[dict exists $params IP_REPO_PATHS]} {
		set ip_repo_paths [dict get $params IP_REPO_PATHS]
		foreach ip_repo_path $ip_repo_paths {
			if {![file exists $ip_repo_path]} {
				error "Error: IP repo path '$ip_repo_path' not found!"
			}
			set_property ip_repo_paths $ip_repo_path $obj
		}
	}
	update_ip_catalog

	# -------------------------------------------------------------------------
	# Synthesis HDL
	# -------------------------------------------------------------------------
	#
	# Create the 'sources_1' fileset (if it does not exist)
	if {[string equal [get_filesets -quiet sources_1] ""]} {
		create_fileset -srcset sources_1
	}

	# HDL source list
	set sources [dict get $params SOURCES]

	# Add the HDL source to the source fileset
	set obj [get_filesets sources_1]
	if {[llength $sources]} {
		add_files -norecurse -fileset $obj $sources
	}

	# Set the top-level file
	set_property top $board $obj

	# Set the top-level generics
	set generics [dict get $params GENERICS]
	if {[llength $generics]} {
		set_property GENERIC $generics $obj
	}

	# -------------------------------------------------------------------------
	# Synthesis Constraints
	# -------------------------------------------------------------------------
	#
	if {[string equal [get_filesets -quiet constrs_1] ""]} {
		create_fileset -constrset constrs_1
	}

	# Constraints files list
	set constraints [dict get $params CONSTRAINTS]

	# Add the constraint file to the constraints fileset
	set obj [get_filesets constrs_1]
	add_files -norecurse -fileset $obj $constraints

	# Constraints 'Used in' checkboxes
	foreach filename $constraints {

		# Remove XDC and unmanaged Tcl files from synthesis
		set_property USED_IN_SYNTHESIS false [get_files $filename]

		# Remove unmanaged Tcl files from simulation
		set ext [file extension $filename]
		if {[string equal $ext .tcl]} {
			set_property USED_IN_SIMULATION false [get_files $filename]
		}
	}

	# -------------------------------------------------------------------------
	# IP Core Instances
	# -------------------------------------------------------------------------
	#
	if {[dict exists $params IP_CORES]} {

		# Set the Xilinx IP build directory
		set ip_dir $build/$board.srcs/sources_1/ip
		if {![file exists $ip_dir]} {
			file mkdir $ip_dir
		}

		# Source the IP core Tcl scripts
		set ip_cores [dict get $params IP_CORES]
		foreach ip_core $ip_cores {
			if {![file exists $ip_core]} {
				error "Error: IP core script '$ip_core' not found!"
			}
			source $ip_core
		}
	}

	# -------------------------------------------------------------------------
	# Block Design
	# -------------------------------------------------------------------------
	#
	if {[dict exists $params BLOCK_DESIGNS]} {
		set designs [dict get $params BLOCK_DESIGNS]
		foreach design $designs {
			if {![file exists $design]} {
				error "Error: Block design script '$design' not found!"
			}
			source $design
		}
	}

	# -------------------------------------------------------------------------
	# Simulation File Reports & Optional Simulation Export
	# -------------------------------------------------------------------------
	#
	# Text report
	write_sim_report_txt $build/sim_files.txt

	# CSV report
	write_sim_files_csv $build/sim_files.csv

	# Export simulation scripts (QuestaSim & XSIM) when requested
	if {[dict exists $params EXPORT_SIM] && [dict get $params EXPORT_SIM]} {
		vivado_export_simulation $params
	}

	# -------------------------------------------------------------------------
	# Synthesis
	# -------------------------------------------------------------------------
	#
	# Tool version (year)
	set toolversion [lindex [split [version -short] .] 0]

	# Flow string
	set flow "Vivado Synthesis $toolversion"

	# Create 'synth_1' run (if not found)
	set obj [get_runs -quiet synth_1]
	if {[string equal $obj ""]} {
		create_run -name synth_1 -part $part -flow $flow \
			-strategy "Vivado Synthesis Defaults" \
			-constrset constrs_1
		set obj [get_runs synth_1]
	} else {
		set_property strategy "Vivado Synthesis Defaults" $obj
		set_property flow $flow $obj
		set_property part $part $obj
	}

	# set the current synth run
	current_run -synthesis $obj

	# -------------------------------------------------------------------------
	# Implementation
	# -------------------------------------------------------------------------
	#
	# Flow string
	set flow "Vivado Implementation $toolversion"

	# Create 'impl_1' run (if not found)
	set obj [get_runs -quiet impl_1]
	if {[string equal $obj ""]} {
		create_run -name impl_1 -part $part -flow $flow \
			-strategy "Vivado Implementation Defaults" \
			-constrset constrs_1 -parent_run synth_1
		set obj [get_runs impl_1]
	} else {
		set_property strategy "Vivado Implementation Defaults" $obj
		set_property flow $flow $obj
		set_property part $part $obj
	}

	# set the current impl run
	current_run -implementation $obj

	return
}

# =============================================================================
# Simulation Files & Export
# =============================================================================
#
# -----------------------------------------------------------------------------
# Export Simulation Scripts (QuestaSim & XSIM)
# -----------------------------------------------------------------------------
#
proc vivado_export_simulation {params} {
	set build      [dict get $params BUILD]
	set export_dir "$build/export_sim"

	# Export XSIM scripts for each standalone catalog IP and Block Design
	# (QuestaSim compiles directly from sim_files.csv via scripts/questa/questa.tcl)
	foreach ip [get_ips -quiet] {
		if {[string match "*/bd/*" [get_property IP_FILE $ip]]} {
			continue
		}
		export_simulation -of_objects $ip \
			-directory $export_dir \
			-simulator xsim \
			-use_ip_compiled_libs \
			-force
	}
	foreach bd [get_files -quiet *.bd] {
		export_simulation -of_objects $bd \
			-directory $export_dir \
			-simulator xsim \
			-use_ip_compiled_libs \
			-force
	}
	return
}

# -----------------------------------------------------------------------------
# Simulation Report File
# -----------------------------------------------------------------------------
#
proc write_sim_report_txt {report_name} {

	# Write a report file
	report_compile_order -quiet \
		-of_objects [current_fileset -simset] \
		-file $report_name
}

# -----------------------------------------------------------------------------
# Simulation files dictionary
# -----------------------------------------------------------------------------
#
# Create a dictionary of simulation files that can then be written to file.
# Questasim can read that file to create a simulation files dictionary.
#
proc get_sim_files {} {

	# Get the simulation files
	set filenames [get_files -compile_order sources -used_in simulation]

	# Create a dictionary of file details
	# * the dictionary uses a 1-based index key
	set index 1
	set table [dict create]
	foreach filename $filenames {
		# Skip .elf files
		set ext [file extension $filename]
		if {[string equal $ext ".elf"]} {
			continue
		}
		# Row dictionary key-value pairs
		set row [list \
			FILE_NAME [file tail $filename] \
			FILE_TYPE [join [get_property FILE_TYPE $filename] "_"] \
			LIBRARY   [get_property LIBRARY $filename] \
			FILE_PATH [file dirname $filename] \
		]
		# Add the row to the table
		dict set table $index $row
		incr index
	}
	return $table
}

# -----------------------------------------------------------------------------
# Write a table to CSV file
# -----------------------------------------------------------------------------
#
proc write_table_to_csv {table filename} {
	set fd [open $filename w+]
	set header 0
	dict for {index row} $table {
		if {$header == 0} {
			set keys [dict keys $row]
			puts $fd [join $keys ", "]
			incr header
		}
		set values [dict values $row]
		puts $fd [join $values ", "]
	}
	close $fd
	return
}

# -----------------------------------------------------------------------------
# Write simulation files table to CSV file
# -----------------------------------------------------------------------------
#
proc write_sim_files_csv {filename} {
	set table [get_sim_files]
	write_table_to_csv $table $filename
	return
}

