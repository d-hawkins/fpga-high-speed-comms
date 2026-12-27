# -----------------------------------------------------------------------------
# axis_sgmii_bridge.tcl
#
# Host-Side Controller Class for axis_sgmii_bridge / axis_gmii_bridge_regs.
# -----------------------------------------------------------------------------

catch {AxisSgmiiBridge destroy}

oo::class create AxisSgmiiBridge {
	variable bus
	variable base_addr

	# Register offsets
	variable REG_CTRL
	variable REG_STATUS
	variable REG_LOCAL_LO
	variable REG_LOCAL_HI
	variable REG_REMOTE_LO
	variable REG_REMOTE_HI
	variable REG_FLOW_THRESH
	variable REG_XOFF_TIMEOUT
	variable REG_TX_PKT
	variable REG_RX_PKT
	variable REG_DROP_CRC
	variable REG_DROP_MAC
	variable REG_DROP_TYPE
	variable REG_SEQ_ERR
	variable REG_FLOW_CNT
	variable REG_LINK_INFO

	constructor {axi_bus addr} {
		set bus              $axi_bus
		set base_addr        $addr

		# Register offsets
		set REG_CTRL         0x00
		set REG_STATUS       0x04
		set REG_LOCAL_LO     0x08
		set REG_LOCAL_HI     0x0C
		set REG_REMOTE_LO    0x10
		set REG_REMOTE_HI    0x14
		set REG_FLOW_THRESH  0x18
		set REG_XOFF_TIMEOUT 0x1C
		set REG_TX_PKT       0x20
		set REG_RX_PKT       0x24
		set REG_DROP_CRC     0x28
		set REG_DROP_MAC     0x2C
		set REG_DROP_TYPE    0x30
		set REG_SEQ_ERR      0x34
		set REG_FLOW_CNT     0x38
		set REG_LINK_INFO    0x3C
	}

	method get_ctrl {} {
		return [$bus read_single [expr {$base_addr + $REG_CTRL}]]
	}

	method set_ctrl {val} {
		$bus write_single [expr {$base_addr + $REG_CTRL}] $val
	}

	method get_status {} {
		return [$bus read_single [expr {$base_addr + $REG_STATUS}]]
	}

	method get_link_info {} {
		return [$bus read_single [expr {$base_addr + $REG_LINK_INFO}]]
	}

	method get_enable_an {} {
		return [expr {([my get_link_info] >> 31) & 1}]
	}

	method get_status_vector {} {
		return [expr {[my get_link_info] & 0xFFFF}]
	}

	method is_link_up {} {
		set sv [my get_status_vector]
		return [expr {($sv & 0x3) == 0x3}]
	}

	# Write-any-to-clear each counter register (0x20..0x38)
	method clear_counters {} {
		foreach off [list $REG_TX_PKT $REG_RX_PKT $REG_DROP_CRC \
		                  $REG_DROP_MAC $REG_DROP_TYPE $REG_SEQ_ERR $REG_FLOW_CNT] {
			$bus write_single [expr {$base_addr + $off}] 0x00000000
		}
	}

	method dump_stats {} {
		set ctrl   [my get_ctrl]
		set stat   [my get_status]
		set linfo  [my get_link_info]
		set en_an  [expr {($linfo >> 31) & 1}]
		set an_irq [expr {($linfo >> 16) & 1}]
		set sv     [expr {$linfo & 0xFFFF}]
		set tx_cnt [$bus read_single [expr {$base_addr + $REG_TX_PKT}]]
		set rx_cnt [$bus read_single [expr {$base_addr + $REG_RX_PKT}]]
		set d_crc  [$bus read_single [expr {$base_addr + $REG_DROP_CRC}]]
		set d_mac  [$bus read_single [expr {$base_addr + $REG_DROP_MAC}]]
		set d_type [$bus read_single [expr {$base_addr + $REG_DROP_TYPE}]]
		set d_seq  [$bus read_single [expr {$base_addr + $REG_SEQ_ERR}]]
		set f_cnt  [$bus read_single [expr {$base_addr + $REG_FLOW_CNT}]]
		set f_rx   [expr {($f_cnt >> 16) & 0xFFFF}]
		set f_tx   [expr {$f_cnt & 0xFFFF}]

		puts [format "AXIS-SGMII Bridge @ 0x%08X:" $base_addr]
		puts [format "  CTRL=0x%08X  STATUS=0x%08X  LINK_INFO=0x%08X (ENABLE_AN=%d, AN_IRQ=%d, status_vector=0x%04X)" \
			$ctrl $stat $linfo $en_an $an_irq $sv]
		puts [format "  TX_PKT=%d  RX_PKT=%d" $tx_cnt $rx_cnt]
		puts [format "  DROPS: CRC=%d  MAC=%d  TYPE=%d  SEQ_ERR=%d  FLOW(RX=%d, TX=%d)" \
			$d_crc $d_mac $d_type $d_seq $f_rx $f_tx]
	}
}
