# Path to precompiled Vivado libraries for QuestaSim

# -----------------------------------------------------------------------------
# QuestaSim Version
# -----------------------------------------------------------------------------
#
proc questasim_version {} {
	# QuestaSim version details
	set ver_str [vsim -version]
	if {[string match "Questa Sim*" $ver_str] == 1} {
			set ver_name "QuestaSim"
	} elseif {[string match "*ModelSim*" $ver_str] == 1} {
			set ver_name "ModelSim"
	} else {
			error "Error: ModelSim/QuestaSim tool name parse failed!"
	}
	# Regular expression syntax:
	#  - find the version number in <number>.<number> format
	#    eg., 10.6 or 10.7
	#  - and then everything up until the next space, which may
	#    or may not include a letter, eg., 10.6c vs 10.7 (no letter)
	if {[regexp {vsim (\d+[.]\d+\S*)} $ver_str match ver_number] != 1} {
			error "Error: $ver_name version parse failed!"
	}
	return $ver_number
}

# -----------------------------------------------------------------------------
# Vivado Environment Variable
# -----------------------------------------------------------------------------
#
proc vivado_env {} {
	if {![info exist ::XILINX_VIVADO]} {
		if {[info exist ::env(XILINX_VIVADO)]} {
			set ::XILINX_VIVADO [file normalize $::env(XILINX_VIVADO)]
		} else {
			error "The environment variable XILINX_VIVADO is not set!"
		}
	}
	return
}

# -----------------------------------------------------------------------------
# Vivado Compiled Libraries Path
# -----------------------------------------------------------------------------
#
proc get_xilinx_lib_dir {} {
	vivado_env
	set ver_number [questasim_version]
	set lib_path $::XILINX_VIVADO/compile_simlib/questasim_${ver_number}
	return $lib_path
}
