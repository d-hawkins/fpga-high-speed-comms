# -----------------------------------------------------------------------------
# jtag_cmds_axi_gpio.tcl
#
# AMD/Xilinx AXI GPIO (PG144) Host-Side Controller Class (TclOO).
# -----------------------------------------------------------------------------

catch {AxiGpio destroy}

oo::class create AxiGpio {
	variable bus
	variable base_addr

	# Register offsets
	variable GPIO_DATA
	variable GPIO_TRI
	variable GPIO2_DATA
	variable GPIO2_TRI

	constructor {axi_bus addr} {
		set bus        $axi_bus
		set base_addr  $addr

		# Register offsets
		set GPIO_DATA  0x00
		set GPIO_TRI   0x04
		set GPIO2_DATA 0x08
		set GPIO2_TRI  0x0C
	}

	method write_ch1 {val} {
		$bus write_single [expr {$base_addr + $GPIO_DATA}] $val
	}

	method read_ch1 {} {
		return [$bus read_single [expr {$base_addr + $GPIO_DATA}]]
	}

	method set_tri1 {val} {
		$bus write_single [expr {$base_addr + $GPIO_TRI}] $val
	}

	method write_ch2 {val} {
		$bus write_single [expr {$base_addr + $GPIO2_DATA}] $val
	}

	method read_ch2 {} {
		return [$bus read_single [expr {$base_addr + $GPIO2_DATA}]]
	}

	method set_tri2 {val} {
		$bus write_single [expr {$base_addr + $GPIO2_TRI}] $val
	}
}
