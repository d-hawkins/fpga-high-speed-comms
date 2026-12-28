# -----------------------------------------------------------------------------
# xsim.tcl
#
# Vivado XSIM + IP/BD simulation utilities (Windows-safe via file nativename).
# -----------------------------------------------------------------------------

proc xsim_vivado_env {} {
	if {![info exists ::XILINX_VIVADO]} {
		if {[info exists ::env(XILINX_VIVADO)]} {
			set ::XILINX_VIVADO [file normalize $::env(XILINX_VIVADO)]
		} else {
			error "Error: The environment variable XILINX_VIVADO is not set!"
		}
	}
	return
}

# Resolve a Vivado XSIM executable (xvlog, xvhdl, xelab, xsim) in native OS form.
proc xsim_bin {tool} {
	xsim_vivado_env
	set bin_dir "$::XILINX_VIVADO/bin"
	if {$::tcl_platform(platform) eq "windows"} {
		set candidate "$bin_dir/${tool}.bat"
		if {[file exists $candidate]} {
			return [file nativename $candidate]
		}
	}
	return [file nativename "$bin_dir/$tool"]
}

# Read plain-text ../tests.lst (one test name per line, ignoring # comments).
proc xsim_read_tests {filename} {
	if {![file exists $filename]} {
		error "Error: Test list file '$filename' not found!"
	}
	set tests {}
	set fd [open $filename r]
	foreach line [split [read $fd] "\n"] {
		set trimmed [string trim $line]
		if {[string length $trimmed] == 0 || [string index $trimmed 0] eq "#"} {
			continue
		}
		lappend tests $trimmed
	}
	close $fd
	return $tests
}

# Compile Vivado-exported XSIM IP/BD directories and generate local xsim.ini.
proc xsim_compile_exports {export_dirs lib_map {base_ini ""}} {
	set orig_dir [pwd]
	set xvlog_exe [xsim_bin xvlog]
	set xvhdl_exe [xsim_bin xvhdl]

	foreach d $export_dirs {
		if {![file isdirectory $d]} {
			error "Error: Exported XSIM directory '$d' not found!"
		}
		cd $d
		if {[file exists "vhdl.prj"]} {
			exec -ignorestderr $xvhdl_exe -m64 --relax -prj [file nativename "vhdl.prj"] >@ stdout 2>@ stderr
		}
		if {[file exists "vlog.prj"]} {
			exec -ignorestderr $xvlog_exe -m64 --relax -L xilinx_vip -prj [file nativename "vlog.prj"] >@ stdout 2>@ stderr
		}
		cd $orig_dir
	}

	if {[string length $base_ini] == 0} {
		set base_ini "[lindex $export_dirs 0]/xsim.ini"
	}

	set fd_in [open $base_ini r]
	set lines [split [read $fd_in] "\n"]
	close $fd_in

	set fd_out [open "xsim.ini" w]
	foreach line $lines {
		set skip 0
		dict for {lib_name lib_path} $lib_map {
			if {[string match "${lib_name}=*" [string trim $line]]} {
				set skip 1
				break
			}
		}
		if {!$skip} {
			puts $fd_out $line
		}
	}
	dict for {lib_name lib_path} $lib_map {
		puts $fd_out "${lib_name}=[file nativename $lib_path]"
	}
	close $fd_out
	return
}

# Extract unique -L <lib> flags from a Vivado-generated xelab.bat or *.sh script.
proc xsim_extract_bd_libs {script_files} {
	set libs {}
	foreach sf $script_files {
		if {![file exists $sf]} {
			continue
		}
		set fd [open $sf r]
		set content [read $fd]
		close $fd
		foreach match [regexp -all -inline {\-L [a-zA-Z0-9_]+} $content] {
			set lib_name [lindex $match 1]
			if {[lsearch -exact $libs $lib_name] == -1} {
				lappend libs $lib_name
			}
		}
	}
	set args {}
	foreach l $libs {
		lappend args -L $l
	}
	return $args
}

# Compile RTL + UVM testbench (../compile.f) and elaborate snapshot via xelab.
proc xsim_build {snapshot {xvlog_args {}} {xelab_args {}} {debug_lvl "typical"}} {
	xsim_vivado_env
	set xvlog_exe [xsim_bin xvlog]
	set xelab_exe [xsim_bin xelab]
	set glbl_file [file nativename "$::XILINX_VIVADO/data/verilog/src/glbl.v"]
	set comp_file [file nativename "../compile.f"]

	exec -ignorestderr $xvlog_exe -sv -L uvm -L xpm {*}$xvlog_args $glbl_file -f $comp_file >@ stdout 2>@ stderr

	set fd [open "xelab_args.f" w]
	foreach arg $xelab_args {
		puts $fd $arg
	}
	close $fd

	exec -ignorestderr $xelab_exe -L uvm -L xpm -L unisims_ver -L unimacro_ver -L secureip \
		-f [file nativename "xelab_args.f"] \
		-timescale 1ns/1ps -debug $debug_lvl tb_top glbl -s $snapshot >@ stdout 2>@ stderr
	return
}

# Run a single UVM test either from inside active xsim shell or via external xsim process.
proc xsim_run_uvm_test {test_name snapshot {xsim_args {}} {verbosity "UVM_MEDIUM"} {gui 0} {log_file ""}} {
	if {[info commands run] ne "" && [info commands get_waves] ne ""} {
		if {$gui} {
			if {[file exists wave.tcl]} {
				source wave.tcl
			}
			log_wave -recursive *
		}
		run all
		return
	}

	set xsim_exe [xsim_bin xsim]
	set fd [open "xsim_args.f" w]
	puts $fd "-testplusarg UVM_TESTNAME=$test_name"
	puts $fd "-testplusarg UVM_VERBOSITY=$verbosity"
	if {$gui} {
		puts $fd "-testplusarg GUI_MODE=1"
	}
	close $fd

	set sim_tcl [file nativename [info script]]
	if {$gui} {
		exec -ignorestderr $xsim_exe $snapshot -gui -onfinish stop {*}$xsim_args \
			-f [file nativename "xsim_args.f"] -tclbatch $sim_tcl &
	} else {
		set log_args {}
		if {[string length $log_file] > 0} {
			set log_args [list -log [file nativename $log_file]]
		}
		exec -ignorestderr $xsim_exe $snapshot -onfinish quit {*}$xsim_args \
			-f [file nativename "xsim_args.f"] {*}$log_args -tclbatch $sim_tcl >@ stdout 2>@ stderr
	}
	return
}

# Dynamically register `<test_name>` commands for interactive Tcl/GUI execution.
proc xsim_define_uvm_tests {tests snapshot {xsim_args {}}} {
	set ::XSIM_SNAPSHOT $snapshot
	set ::XSIM_ARGS     $xsim_args

	foreach t $tests {
		proc ::$t {{verbosity "UVM_MEDIUM"}} [format {
			xsim_run_uvm_test %s $::XSIM_SNAPSHOT $::XSIM_ARGS $verbosity 1
		} [list $t]]
	}

	if {[info commands run] eq ""} {
		puts ""
		puts "Vivado XSIM ($snapshot) ready."
		puts "Available UVM test commands (launches XSIM GUI + wave.tcl):"
		foreach t $tests {
			puts "  $t"
		}
		puts ""
	}
	return
}
