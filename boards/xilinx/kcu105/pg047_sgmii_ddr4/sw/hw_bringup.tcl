# -----------------------------------------------------------------------------
# hw_bringup.tcl
#
# KCU105 PG047 SGMII DDR4 Hardware Bring-Up & Diagnostic Suite (TclOO).
# Reads ENABLE_AN and SGMII status_vector directly from AxisSgmiiBridge
# REG_LINK_INFO (0x303C) in the clk125_out domain.
#
# Usage in Vivado Hardware Manager Tcl Console:
#   source -notrace ../sw/hw_bringup.tcl
#   kcu105_bringup         ;# Bring up board (auto-detects ENABLE_AN from 0x303C)
#   kcu105_hw_selftest     ;# Run JTAG/MDIO/Bridge register & link self-test
#   kcu105_status          ;# Print link speed, duplex, and bridge counters
#   kcu105_set_speed 100   ;# Advertise 1000, 100, or 10 Mbps on Marvell PHY & restart AN
#   kcu105_dump_stats      ;# Print detailed bridge packet & drop counters
#   kcu105_clear_stats     ;# Clear bridge packet & drop counters
#   kcu105_phy_dump        ;# Dump Marvell 88E1111 (& PG047 PCS/PMA if ENABLE_AN=1)
# -----------------------------------------------------------------------------

set repo [file normalize [exec git rev-parse --show-toplevel]]

source "$repo/scripts/vivado/jtag_cmds_axi_master.tcl"
source "$repo/scripts/vivado/jtag_cmds_axi_gpio.tcl"
source "$repo/cores/ethernet_1g/axil_mdio_master/sw/axil_mdio_master.tcl"
source "$repo/cores/ethernet_1g/axis_sgmii_bridge/sw/axis_sgmii_bridge.tcl"

catch {EthernetPhy destroy}
catch {Marvell88E1111 destroy}
catch {Pg047PcsPma destroy}

# =============================================================================
# Ethernet PHY Base Class
# =============================================================================
oo::class create EthernetPhy {
	variable mdio
	variable phy_addr

	constructor {mdio_ctrl addr} {
		set mdio     $mdio_ctrl
		set phy_addr $addr
	}

	method read_reg {reg} {
		return [$mdio c22_read $phy_addr $reg]
	}

	method write_reg {reg data} {
		$mdio c22_write $phy_addr $reg $data
	}

	method dump_basic_regs {} {
		set bmcr [my read_reg 0]
		set bmsr [my read_reg 1]
		set id1  [my read_reg 2]
		set id2  [my read_reg 3]
		puts [format "PHY @ addr %d: BMCR=0x%04X  BMSR=0x%04X  PHYID=0x%04X_%04X" \
			$phy_addr $bmcr $bmsr $id1 $id2]
	}
}

# =============================================================================
# Marvell 88E1111 Copper/SGMII PHY Class
# =============================================================================
oo::class create Marvell88E1111 {
	superclass EthernetPhy

	constructor {mdio_ctrl addr} {
		next $mdio_ctrl $addr
	}

	# Enable (1) or disable (0) SGMII-side Auto-Negotiation (Page 1, Reg 0 bit 12)
	method set_sgmii_an {enable} {
		my write_reg 22 1
		set sgmii_bmcr [my read_reg 0]
		if {$enable} {
			set sgmii_bmcr [expr {$sgmii_bmcr | (1 << 12) | (1 << 9)}]
		} else {
			set sgmii_bmcr [expr {$sgmii_bmcr & ~(1 << 12)}]
		}
		my write_reg 0 $sgmii_bmcr
		set rb [my read_reg 0]
		my write_reg 22 0
		puts [format "  Marvell 88E1111 SGMII BMCR (Page 1 Reg 0) = 0x%04X (SGMII_AN=%d)" \
			$rb [expr {($rb >> 12) & 1}]]
	}

	# Configure Copper Auto-Negotiation speed advertisement (1000, 100, or 10 Mbps)
	method set_advertised_speed {speed_mbps} {
		switch -- $speed_mbps {
			1000 {
				my write_reg 9 0x0200
				my write_reg 4 0x01E1
			}
			100 {
				my write_reg 9 0x0000
				my write_reg 4 0x0181
			}
			10 {
				my write_reg 9 0x0000
				my write_reg 4 0x0061
			}
			default {
				error "Unsupported speed '$speed_mbps' (expected 1000, 100, or 10)"
			}
		}
		my write_reg 0 0x1340
	}

	method dump_detailed {} {
		my dump_basic_regs
		set an_adv   [my read_reg 4]
		set an_lpa   [my read_reg 5]
		set g_ctrl   [my read_reg 9]
		set g_stat   [my read_reg 10]
		set pssr     [my read_reg 17]
		set link     [expr {($pssr >> 10) & 1}]
		set duplex   [expr {($pssr >> 13) & 1 ? "Full" : "Half"}]
		set spd_code [expr {($pssr >> 14) & 3}]
		set spd_str  [lindex {"10M" "100M" "1000M" "Reserved"} $spd_code]
		puts [format "  AN_ADV=0x%04X  AN_LPA=0x%04X  1000BT_CTRL=0x%04X  1000BT_STAT=0x%04X" \
			$an_adv $an_lpa $g_ctrl $g_stat]
		puts [format "  PSSR(Reg17)=0x%04X -> Copper Link=%d, Speed=%s, Duplex=%s" \
			$pssr $link $spd_str $duplex]
	}
}

# =============================================================================
# Xilinx PG047 1G/2.5G Ethernet PCS/PMA Class
# =============================================================================
oo::class create Pg047PcsPma {
	superclass EthernetPhy

	constructor {mdio_ctrl addr} {
		next $mdio_ctrl $addr
	}

	method enable_sgmii_an {} {
		my write_reg 4 0x0001
		my write_reg 0 0x1340
	}

	method dump_detailed {} {
		my dump_basic_regs
		set an_adv [my read_reg 4]
		set an_lpa [my read_reg 5]
		set an_exp [my read_reg 6]
		puts [format "  PCS AN_ADV=0x%04X  AN_LPA=0x%04X  AN_EXP=0x%04X" \
			$an_adv $an_lpa $an_exp]
	}
}

# =============================================================================
# Helper: Create and Clean Up KCU105 Controller Context
# =============================================================================
proc _kcu105_with_ctx {body_script} {
	upvar 1 jtag jtag gpio gpio mdio mdio extphy extphy pcs pcs bridge bridge

	set jtag   [JtagCommand new]
	set gpio   [AxiGpio new $jtag 0x00000000]
	set mdio   [AxilMdioMaster new $jtag 0x00002000]
	set extphy [Marvell88E1111 new $mdio 7]
	set pcs    [Pg047PcsPma new $mdio 1]
	set bridge [AxisSgmiiBridge new $jtag 0x00003000]

	try {
		uplevel 1 $body_script
	} finally {
		$bridge destroy
		$pcs    destroy
		$extphy destroy
		$mdio   destroy
		$gpio   destroy
		$jtag   destroy
	}
}

# =============================================================================
# 1. Board Bring-Up Sequence (Reads ENABLE_AN & status_vector from Bridge 0x303C)
# =============================================================================
proc kcu105_bringup {} {
	_kcu105_with_ctx {
		puts "=== 1. Setting GPIO LED pattern (0x000001A5 -> LEDs = 0xA5) ==="
		$gpio write_ch1 0x000001A5

		puts "=== 2. Enabling MDIO master and releasing eth_phy_rst_n ==="
		$mdio enable 4
		$mdio set_phy_reset_n 1

		# Poll board GPIO status[16] == eth_reset_n before accessing clk125_out domain
		set locked 0
		for {set i 0} {$i < 100} {incr i} {
			set st [$gpio read_ch2]
			if {($st & (1 << 16)) != 0} {
				set locked 1
				puts [format "  PG047 eth_reset_n asserted (GPIO status=0x%08X)" $st]
				break
			}
			after 10
		}
		if {!$locked} {
			error [format "Error: Timed out waiting for eth_reset_n (status=0x%08X)" $st]
		}

		set enable_an [$bridge get_enable_an]
		puts [format "=== 3. Detected Bridge Build Strap (0x303C\[31\]): ENABLE_AN=%d ===" $enable_an]

		if {$enable_an} {
			puts "=== 4. Enabling SGMII Auto-Negotiation on Marvell PHY & PG047 PCS/PMA ==="
			$extphy set_sgmii_an 1
			$pcs enable_sgmii_an
		} else {
			puts "=== 4. Disabling SGMII Auto-Negotiation on Marvell PHY (ENABLE_AN=0 Fixed-1G mode) ==="
			$extphy set_sgmii_an 0
		}

		puts "=== 5. Waiting for External Marvell 88E1111 Copper Link & SGMII Sync ==="
		set copper_up 0
		for {set i 0} {$i < 50} {incr i} {
			set pssr [$extphy read_reg 17]
			if {($pssr & (1 << 10)) != 0 && [$bridge is_link_up]} {
				set copper_up 1
				break
			}
			after 100
		}
		if {!$copper_up} {
			puts "Warning: Timed out waiting for Copper + SGMII link up."
		}
		after 200
		$bridge clear_counters

		$extphy dump_detailed
		if {$enable_an} {
			$pcs dump_detailed
		}

		puts "=== 6. Checking Final Board GPIO, DDR4 Calibration, SGMII Link & Bridge Counters ==="
		set st [$gpio read_ch2]
		set pb [expr {($st >> 24) & 0x1F}]
		set sw [expr {($st >> 20) & 0x0F}]
		set ddr_cal [expr {($st >> 17) & 1}]
		set eth_rst [expr {($st >> 16) & 1}]
		set lb [expr {$st & 0xFFFF}]
		set sv [$bridge get_status_vector]
		puts [format "  Board GPIO (0x0008): status=0x%08X (PB=0x%02X, SW=0x%X, ddr4_calib=%d, eth_reset_n=%d, ctrl_lb=0x%04X)" \
		$st $pb $sw $ddr_cal $eth_rst $lb]
		if {!$ddr_cal} {
		puts "Warning: DDR4 MIG calibration has not completed (status\[17\] == 0)!"
		}
		puts [format "  SGMII Link (0x303C): status_vector=0x%04X (link_up=%d, sync=%d)" \
		$sv [expr {$sv & 1}] [expr {($sv >> 1) & 1}]]
		$bridge dump_stats

	}
}

# =============================================================================
# 2. Hardware Self-Test (Reads ENABLE_AN & status_vector from Bridge 0x303C)
# =============================================================================
proc kcu105_hw_selftest {} {
	_kcu105_with_ctx {
		set enable_an [$bridge get_enable_an]

		puts "============================================================"
		puts "Running KCU105 PG047 SGMII Hardware Self-Test (ENABLE_AN=$enable_an)"
		puts "============================================================"

		# Test 1: GPIO LED & control[15:0] -> status[15:0] loopback readback
		foreach pat {0x000001A5 0x0000015A} {
			$gpio write_ch1 $pat
			set rb1 [$gpio read_ch1]
			set rb2 [expr {[$gpio read_ch2] & 0xFFFF}]
			if {$rb1 != $pat || $rb2 != ($pat & 0xFFFF)} {
				error [format "FAIL \[GPIO\]: wrote 0x%08X, ch1=0x%08X, status\[15:0\]=0x%04X" $pat $rb1 $rb2]
			}
		}
		puts "PASS \[GPIO\]: Channel 1 & status\[15:0\] loopback verified (0x01A5 / 0x015A)"

		# Test 2: Marvell 88E1111 PHY ID check (OUI 0x0141, Model 0x0C)
		set id1 [$extphy read_reg 2]
		set id2 [$extphy read_reg 3]
		if {$id1 != 0x0141 || ($id2 & 0xFFF0) != 0x0CC0} {
			error [format "FAIL \[MDIO_EXT\]: Unexpected Marvell PHY ID 0x%04X_%04X" $id1 $id2]
		}
		puts [format "PASS \[MDIO_EXT\]: Marvell 88E1111 detected (PHYID=0x%04X_%04X)" $id1 $id2]

		# Test 3: PG047 PCS/PMA ID check (when ENABLE_AN=1)
		if {$enable_an} {
			set pcs_id1 [$pcs read_reg 2]
			set pcs_id2 [$pcs read_reg 3]
			if {$pcs_id1 != 0x0174 || $pcs_id2 != 0x0C00} {
				error [format "FAIL \[MDIO_PCS\]: Unexpected PG047 PHY ID 0x%04X_%04X" $pcs_id1 $pcs_id2]
			}
			puts [format "PASS \[MDIO_PCS\]: PG047 PCS/PMA detected (PHYID=0x%04X_%04X)" $pcs_id1 $pcs_id2]
		} else {
			puts "SKIP \[MDIO_PCS\]: PG047 MDIO disabled in Fixed-1G mode (ENABLE_AN=0)"
		}

		# Test 4: DDR4 calibration & SGMII link synchronization via GPIO 0x0008 & Bridge 0x303C
		set st [$gpio read_ch2]
		set sv [$bridge get_status_vector]
		if {(($st >> 17) & 1) != 1} {
			error [format "FAIL \[DDR4_CALIB\]: DDR4 calibration not complete (GPIO=0x%08X)" $st]
		}
		puts [format "PASS \[DDR4_CALIB\]: DDR4 MIG calibration complete (status\[17\]=1, GPIO=0x%08X)" $st]
		if {(($st >> 16) & 1) != 1 || ($sv & 0x3) != 0x3} {
			error [format "FAIL \[SGMII_LINK\]: Link not up (GPIO=0x%08X, status_vector=0x%04X)" $st $sv]
		}
		puts [format "PASS \[SGMII_LINK\]: SGMII link up & synchronized (status_vector=0x%04X)" $sv]

		# Test 5: Bridge XOFF timeout register R/W + restore & counter clear
		set orig_xoff [$jtag read_single 0x0000301C]
		$jtag write_single 0x0000301C 0x00054321
		set rb_xoff [$jtag read_single 0x0000301C]
		$jtag write_single 0x0000301C $orig_xoff
		if {$rb_xoff != 0x00054321} {
			error [format "FAIL \[BRIDGE_REG\]: XOFF_TIMEOUT R/W mismatch (got 0x%08X)" $rb_xoff]
		}
		$bridge clear_counters
		set tx_cnt [$jtag read_single 0x00003020]
		set rx_cnt [$jtag read_single 0x00003024]
		if {$tx_cnt != 0 || $rx_cnt != 0} {
			error [format "FAIL \[BRIDGE_CNT\]: Counters did not clear (TX=%d, RX=%d)" $tx_cnt $rx_cnt]
		}
		puts "PASS \[BRIDGE\]: Register R/W and counter clear verified"
		puts "============================================================"
		puts "ALL HARDWARE SELF-TESTS PASSED!"
		puts "============================================================"
	}
}

# =============================================================================
# 3. Interactive Speed Selection, Status, Register Dump, and Counter Utilities
# =============================================================================
proc kcu105_set_speed {speed_mbps} {
	_kcu105_with_ctx {
		set enable_an [$bridge get_enable_an]
		if {!$enable_an && $speed_mbps != 1000} {
			puts "Warning: FPGA built with ENABLE_AN=0 (Fixed-1G); PG047 PCS/PMA requires 1000 Mbps."
		}
		puts "Setting Marvell 88E1111 advertised speed to ${speed_mbps} Mbps and restarting Copper AN..."
		$extphy set_advertised_speed $speed_mbps

		# Poll Marvell PSSR(Reg 17) bit 10 (Copper Link Real-Time) up to 4 seconds
		set up 0
		for {set i 0} {$i < 40} {incr i} {
			after 100
			set pssr [$extphy read_reg 17]
			if {($pssr & (1 << 10)) != 0} {
				set up 1
				break
			}
		}
		if {!$up} {
			puts "Warning: Timed out waiting for Copper link to re-establish."
		}
		$extphy dump_detailed
		set sv [$bridge get_status_vector]
		puts [format "  Bridge status_vector=0x%04X (link_up=%d, sync=%d, sv_speed=%d)" \
			$sv [expr {$sv & 1}] [expr {($sv >> 1) & 1}] [expr {($sv >> 10) & 3}]]
	}
}

proc kcu105_status {} {
	_kcu105_with_ctx {
		set st        [$gpio read_ch2]
		set pb        [expr {($st >> 24) & 0x1F}]
		set sw        [expr {($st >> 20) & 0x0F}]
		set ddr_cal   [expr {($st >> 17) & 1}]
		set eth_rst   [expr {($st >> 16) & 1}]
		set lb        [expr {$st & 0xFFFF}]
		set enable_an [$bridge get_enable_an]
		set sv        [$bridge get_status_vector]
		puts [format "Board GPIO (0x0008): status=0x%08X (PB=0x%02X, SW=0x%X, ddr4_calib=%d, eth_reset_n=%d, ctrl_lb=0x%04X)" \
			$st $pb $sw $ddr_cal $eth_rst $lb]
		puts [format "SGMII Link (0x303C): ENABLE_AN=%d, status_vector=0x%04X (link_up=%d, sync=%d)" \
			$enable_an $sv [expr {$sv & 1}] [expr {($sv >> 1) & 1}]]
		$extphy dump_detailed
		$bridge dump_stats
	}
}

proc kcu105_dump_stats {} {
	_kcu105_with_ctx {
		$bridge dump_stats
	}
}

proc kcu105_clear_stats {} {
	_kcu105_with_ctx {
		$bridge clear_counters
		puts "AXIS-SGMII Bridge counters cleared."
	}
}

proc kcu105_phy_dump {} {
	_kcu105_with_ctx {
		set enable_an [$bridge get_enable_an]
		puts "--- External Marvell 88E1111 PHY (addr=7) ---"
		$extphy dump_detailed
		if {$enable_an} {
			puts "--- Internal PG047 PCS/PMA (addr=1) ---"
			$pcs dump_detailed
		}
	}
}
