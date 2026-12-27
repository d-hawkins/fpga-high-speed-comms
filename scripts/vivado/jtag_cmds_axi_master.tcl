# -----------------------------------------------------------------------------
# jtag_cmds_axi_master.tcl
#
# AMD/Xilinx Vivado Hardware Manager JTAG-to-AXI Bridge Master (TclOO).
#
# -----------------------------------------------------------------------------
# Notes
# -----
# 1. JTAG connection
#    When a board has been configured, Hardware Manager needs to connect to
#    the target via the GUI 'Open Target' link or connect_hw_server /
#    open_hw_target Tcl commands before running transactions.
#
# 2. AXI4-Lite vs AXI4-Full
#    - write_single and read_single work with both AXI4_Lite and AXI4_Full
#      JTAG-to-AXI bridges (32-bit or 64-bit data width).
#    - write_burst and read_burst require the bridge to be configured in
#      AXI4_Full mode (maximum 256 beats per burst).
#
# 3. 64-bit AXI4 sub-word access
#    The JTAG-to-AXI bridge cannot control AxSIZE or WSTRB; writes are always
#    full-bus width (32-bit or 64-bit). In 64-bit mode, write_single performs
#    a 64-bit read, 32-bit modify, and 64-bit write.
# -----------------------------------------------------------------------------

catch {JtagCommand destroy}

oo::class create JtagCommand {
	variable axi_name

	# Constructor
	# * Optional hw_axi_name selects a specific core (e.g. "hw_axi_1") when
	#   multiple JTAG-to-AXI bridges exist in the design.
	constructor {{hw_axi_name ""}} {
		set axi_name $hw_axi_name
	}

	# -------------------------------------------------------------------------
	# Resolve JTAG-to-AXI hardware object
	# -------------------------------------------------------------------------
	method get_axi_hw {} {
		if {$axi_name eq ""} {
			set axi_hw [get_hw_axis -quiet]
		} else {
			set axi_hw [get_hw_axis -quiet $axi_name]
		}
		if {[llength $axi_hw] == 0} {
			error "Error: No JTAG-to-AXI core found (check Hardware Manager target connection)!"
		}
		if {[llength $axi_hw] > 1} {
			error "Error: Multiple JTAG-to-AXI cores found ($axi_hw); pass instance name to constructor!"
		}
		return $axi_hw
	}

	# -------------------------------------------------------------------------
	# Protocol checks
	# -------------------------------------------------------------------------
	method check_axi_master {} {
		set axi_hw   [my get_axi_hw]
		set protocol [get_property PROTOCOL $axi_hw]
		if {($protocol ne "AXI4_Full") && ($protocol ne "AXI4_Lite")} {
			error "Error: Unsupported JTAG-to-AXI protocol: '$protocol'!"
		}
		set data_width [get_property AXI_DATA_WIDTH $axi_hw]
		if {($data_width != 32) && ($data_width != 64)} {
			error "Error: Unsupported AXI_DATA_WIDTH: '$data_width'!"
		}
		return $axi_hw
	}

	method protocol_check {} {
		set axi_hw   [my check_axi_master]
		set protocol [get_property PROTOCOL $axi_hw]
		if {$protocol ne "AXI4_Full"} {
			error "Error: Burst commands require AXI4_Full protocol (found '$protocol')!"
		}
		return $axi_hw
	}

	# -------------------------------------------------------------------------
	# Write single 32-bit word
	# -------------------------------------------------------------------------
	method write_single {addr wrdata} {
		if {($addr & 3) != 0} {
			error [format "Error: Unaligned 32-bit write address: 0x%08X!" $addr]
		}

		set axi_hw     [my check_axi_master]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]
		set wdata32    [format "%.8X" [expr {$wrdata & 0xFFFFFFFF}]]

		reset_hw_axi $axi_hw

		if {$axi_dwidth == 32} {
			set axi_addr [format "%.8X" [expr {$addr & 0xFFFFFFFF}]]
			create_hw_axi_txn txn $axi_hw -type WRITE \
				-address $axi_addr -data $wdata32 -len 1 -force -quiet
			try {
				run_hw_axi [get_hw_axi_txns txn] -quiet
			} finally {
				delete_hw_axi_txn -quiet txn
			}
		} else {
			# 64-bit bus requires read-modify-write of 32-bit sub-word
			set axi_addr [format "%.8X" [expr {$addr & ~7 & 0xFFFFFFFF}]]
			create_hw_axi_txn txn $axi_hw -type READ \
				-address $axi_addr -len 1 -force -quiet
			try {
				run_hw_axi [get_hw_axi_txns txn] -quiet
				set rstr [get_property DATA [get_hw_axi_txn txn]]
			} finally {
				delete_hw_axi_txn -quiet txn
			}

			set data_sel [expr {($addr >> 2) & 1}]
			if {$data_sel} {
				set axi_wrdata [string replace $rstr 0 7 $wdata32]
			} else {
				set axi_wrdata [string replace $rstr 8 15 $wdata32]
			}

			create_hw_axi_txn txn $axi_hw -type WRITE \
				-address $axi_addr -data $axi_wrdata -len 1 -force -quiet
			try {
				run_hw_axi [get_hw_axi_txns txn] -quiet
			} finally {
				delete_hw_axi_txn -quiet txn
			}
		}
		return
	}

	# -------------------------------------------------------------------------
	# Read single 32-bit word
	# -------------------------------------------------------------------------
	method read_single {addr} {
		if {($addr & 3) != 0} {
			error [format "Error: Unaligned 32-bit read address: 0x%08X!" $addr]
		}

		set axi_hw     [my check_axi_master]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]

		if {$axi_dwidth == 32} {
			set axi_addr [format "%.8X" [expr {$addr & 0xFFFFFFFF}]]
		} else {
			set axi_addr [format "%.8X" [expr {$addr & ~7 & 0xFFFFFFFF}]]
		}

		reset_hw_axi $axi_hw

		create_hw_axi_txn txn $axi_hw -type READ \
			-address $axi_addr -len 1 -force -quiet
		try {
			run_hw_axi [get_hw_axi_txns txn] -quiet
			set rstr [get_property DATA [get_hw_axi_txn txn]]
		} finally {
			delete_hw_axi_txn -quiet txn
		}

		if {$axi_dwidth == 32} {
			set rddata [expr "0x$rstr"]
		} else {
			set data_sel [expr {($addr >> 2) & 1}]
			if {$data_sel} {
				set rddata [expr "0x[string range $rstr 0 7]"]
			} else {
				set rddata [expr "0x[string range $rstr 8 15]"]
			}
		}
		return $rddata
	}

	# -------------------------------------------------------------------------
	# Write burst block (up to 256 AXI beats)
	# -------------------------------------------------------------------------
	method write_burst_block {addr wrdata} {
		set len [llength $wrdata]
		if {$len == 0} {
			return
		}

		set axi_hw     [my protocol_check]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]

		if {$axi_dwidth == 32} {
			set len_max 256
			set txn_len $len
		} else {
			set len_max 512
			if {($len % 2) != 0} {
				error "Error: Write burst length must be even for 64-bit AXI bus!"
			}
			set txn_len [expr {$len / 2}]
		}
		if {$len > $len_max} {
			error "Error: Write burst length ($len) exceeds maximum ($len_max)!"
		}

		set axi_addr [format "%.8X" [expr {$addr & 0xFFFFFFFF}]]
		set wstr ""
		foreach data $wrdata {
			set wstr [format "%.8X%s" [expr {$data & 0xFFFFFFFF}] $wstr]
		}

		reset_hw_axi $axi_hw

		create_hw_axi_txn txn $axi_hw -type WRITE \
			-address $axi_addr -data $wstr -len $txn_len -force -quiet
		try {
			run_hw_axi [get_hw_axi_txns txn] -quiet
		} finally {
			delete_hw_axi_txn -quiet txn
		}
		return
	}

	# -------------------------------------------------------------------------
	# Read burst block (up to 256 AXI beats)
	# -------------------------------------------------------------------------
	method read_burst_block {addr {len 1}} {
		if {$len <= 0} {
			return {}
		}

		set axi_hw     [my protocol_check]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]

		if {$axi_dwidth == 32} {
			set len_max 256
			set txn_len $len
		} else {
			set len_max 512
			if {($len % 2) != 0} {
				error "Error: Read burst length must be even for 64-bit AXI bus!"
			}
			set txn_len [expr {$len / 2}]
		}
		if {$len > $len_max} {
			error "Error: Read burst length ($len) exceeds maximum ($len_max)!"
		}

		set axi_addr [format "%.8X" [expr {$addr & 0xFFFFFFFF}]]

		reset_hw_axi $axi_hw

		create_hw_axi_txn txn $axi_hw -type READ \
			-address $axi_addr -len $txn_len -force -quiet
		try {
			run_hw_axi [get_hw_axi_txns txn] -quiet
			set rstr [get_property DATA [get_hw_axi_txn txn]]
		} finally {
			delete_hw_axi_txn -quiet txn
		}

		set rddata {}
		for {set i 0} {$i < $len} {incr i} {
			set start [expr {8 * ($len - 1 - $i)}]
			set end   [expr {$start + 7}]
			lappend rddata [expr "0x[string range $rstr $start $end]"]
		}
		return $rddata
	}

	# -------------------------------------------------------------------------
	# Write burst (arbitrary length, automatically split across 256-beat bounds)
	# -------------------------------------------------------------------------
	method write_burst {addr wdata} {
		set axi_hw     [my protocol_check]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]

		if {$axi_dwidth == 32} {
			if {($addr & 3) != 0} {
				error "Error: Address must be 32-bit aligned!"
			}
			set max_burst_length 256
		} else {
			if {($addr & 7) != 0} {
				error "Error: Address must be 64-bit aligned!"
			}
			set max_burst_length 512
		}

		set burst_offset     [expr {($addr / 4) % $max_burst_length}]
		set size             [llength $wdata]
		set number_of_bursts [expr {($burst_offset + $size + ($max_burst_length - 1)) / $max_burst_length}]

		set start_addr $addr
		set offset     0
		for {set i 0} {$i < $number_of_bursts} {incr i} {
			set burst_length $max_burst_length
			if {$i == ($number_of_bursts - 1)} {
				set burst_length [expr {$size - $offset}]
			} elseif {$i == 0} {
				set burst_length [expr {$max_burst_length - $burst_offset}]
			}

			set bdata [lrange $wdata $offset [expr {$offset + $burst_length - 1}]]
			my write_burst_block $start_addr $bdata

			incr offset $burst_length
			incr start_addr [expr {4 * $burst_length}]
		}
		return
	}

	# -------------------------------------------------------------------------
	# Read burst (arbitrary length, automatically split across 256-beat bounds)
	# -------------------------------------------------------------------------
	method read_burst {addr {len 1}} {
		set axi_hw     [my protocol_check]
		set axi_dwidth [get_property AXI_DATA_WIDTH $axi_hw]

		if {$axi_dwidth == 32} {
			if {($addr & 3) != 0} {
				error "Error: Address must be 32-bit aligned!"
			}
			set max_burst_length 256
		} else {
			if {($addr & 7) != 0} {
				error "Error: Address must be 64-bit aligned!"
			}
			set max_burst_length 512
		}

		set burst_offset     [expr {($addr / 4) % $max_burst_length}]
		set number_of_bursts [expr {($burst_offset + $len + ($max_burst_length - 1)) / $max_burst_length}]

		set rdata      {}
		set start_addr $addr
		set offset     0
		for {set i 0} {$i < $number_of_bursts} {incr i} {
			set burst_length $max_burst_length
			if {$i == ($number_of_bursts - 1)} {
				set burst_length [expr {$len - $offset}]
			} elseif {$i == 0} {
				set burst_length [expr {$max_burst_length - $burst_offset}]
			}

			set bdata [my read_burst_block $start_addr $burst_length]
			lappend rdata {*}$bdata

			incr offset $burst_length
			incr start_addr [expr {4 * $burst_length}]
		}
		return $rdata
	}
}
