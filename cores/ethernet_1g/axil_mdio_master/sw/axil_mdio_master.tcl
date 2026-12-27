# -----------------------------------------------------------------------------
# axil_mdio_master.tcl
#
# Host-Side Controller Class for axil_mdio_master (Clause 22 & Clause 45).
# -----------------------------------------------------------------------------

catch {AxilMdioMaster destroy}

oo::class create AxilMdioMaster {
	variable bus
	variable base_addr

	# Register offsets
	variable CTRL_CONFIG
	variable ADDR_OP
	variable WR_DATA
	variable RD_STATUS
	variable PHY_CTRL_STAT

	constructor {axi_bus addr} {
		set bus           $axi_bus
		set base_addr     $addr

		# Register offsets
		set CTRL_CONFIG   0x00
		set ADDR_OP       0x04
		set WR_DATA       0x08
		set RD_STATUS     0x0C
		set PHY_CTRL_STAT 0x10
	}

	method enable {{clk_div 4}} {
		set val [expr {(1 << 31) | ($clk_div & 0xFFFF)}]
		$bus write_single [expr {$base_addr + $CTRL_CONFIG}] $val
	}

	method disable {} {
		$bus write_single [expr {$base_addr + $CTRL_CONFIG}] 0x00000000
	}

	# Deassert (1) or assert (0) active-low PHY reset output (offset 0x10 bit 31)
	method set_phy_reset_n {deassert} {
		set val [expr {$deassert ? 0x80000000 : 0x00000000}]
		$bus write_single [expr {$base_addr + $PHY_CTRL_STAT}] $val
	}

	method wait_done {{max_polls 200}} {
		for {set i 0} {$i < $max_polls} {incr i} {
			set st [$bus read_single [expr {$base_addr + $RD_STATUS}]]
			if {($st & 0x80000000) == 0} {
				return $st
			}
		}
		error "Error: MDIO master timed out waiting for stat_busy to clear!"
	}

	# Clause 22 Write: ADDR_OP [17:16]=2'b01, [12:8]=phy, [4:0]=reg
	method c22_write {phy reg data} {
		$bus write_single [expr {$base_addr + $WR_DATA}] [expr {$data & 0xFFFF}]
		set cmd [expr {(1 << 16) | (($phy & 0x1F) << 8) | ($reg & 0x1F)}]
		$bus write_single [expr {$base_addr + $ADDR_OP}] $cmd
		set st [my wait_done]
		if {($st & (1 << 29)) != 0} {
			error [format "Error: MDIO C22 write NO_ACK (phy=%d reg=%d)" $phy $reg]
		}
	}

	# Clause 22 Read: ADDR_OP [17:16]=2'b10, [12:8]=phy, [4:0]=reg
	method c22_read {phy reg} {
		set cmd [expr {(2 << 16) | (($phy & 0x1F) << 8) | ($reg & 0x1F)}]
		$bus write_single [expr {$base_addr + $ADDR_OP}] $cmd
		set st [my wait_done]
		if {($st & (1 << 29)) != 0} {
			error [format "Error: MDIO C22 read NO_ACK (phy=%d reg=%d)" $phy $reg]
		}
		return [expr {$st & 0xFFFF}]
	}
}
