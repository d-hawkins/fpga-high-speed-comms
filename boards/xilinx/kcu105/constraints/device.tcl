# -----------------------------------------------------------------------------
# device.tcl
#
# 12/23/2026 D. W. Hawkins (dwh@caltech.edu)
#
# Xilinx Kintex UltraScale KCU105 device constraints file.
#
# -----------------------------------------------------------------------------
# References
# ----------
#
# [1] Xilinx, "UG570: UltraScale Architecture Configuration User Guide",
#     v1.12, March 31, 2020.
#
#
# [2] Xilinx, "KCU105 EVALUATION PLATFORM HW-U1-KCU105 schematic",
#     version 1.1, 5/20/2015.
#
# -----------------------------------------------------------------------------

proc apply_device_constraints {} {

	# -------------------------------------------------------------------------
	# Configuration Voltage
	# -------------------------------------------------------------------------
	#
	# Suppress Implementation Warning Message
	#
	# Configuration bank voltage select (CFGBVS) (see p38 [1])
	#  * GND  = 1.5/1.8V
	#  * VCCO = 2.5/3.3V
	# The KCU105 board has CFGBVS tied to ground (see p3 [2]) and
	# Bank 0 is powered from 1.8V
	#
	set_property CFGBVS         GND  [current_design]
	set_property CONFIG_VOLTAGE 1.8  [current_design]

	# -------------------------------------------------------------------------
	# Configuration mode
	# -------------------------------------------------------------------------
	#
	# The configuration mode options for the KCU105 device can be listed using:
	#
	# list_property_value CONFIG_MODE [current_design]
	# SPIx1 SPIx2 SPIx4 SPIx8 M_SERIAL S_SERIAL BPI8 BPI16 S_SELECTMAP
	# S_SELECTMAP16 S_SELECTMAP32 B_SCAN M_SELECTMAP M_SELECTMAP16
	#

	# Single Quad SPI mode (4-bit configuration from one QSPI flash)
	#set_property CONFIG_MODE SPIx4 [current_design]

	# Dual Quad SPI mode (8-bit configuration from two QSPI flash)
	set_property CONFIG_MODE SPIx8 [current_design]

	# -------------------------------------------------------------------------
	# Bitstream compression
	# -------------------------------------------------------------------------
	#
	# The XCKU040 configuration bitstream size is (Table 1-4, UG570)
	# 128,055,264 bits = 16,006,908 bytes = 15,631.75kB. Windows Explorer
	# shows the .bit file size as 15,632kB, and the Properties show the
	# .bit file size is 16,007,017 bytes. The additional 109 bytes in the
	# .bit file are due to the header. Opening the .bit file in hex and
	# viewing the offset at 109 bytes (0x6D), you will see the 0xFF that
	# is the start of the binary bitstream.
	#
	# Turning on bitstream compression reduces the 'blinky' .bit file size
	# to 2,239,167 bytes, so about 14% of the uncompressed image size.
	# Leave compression on by default.
	#
	set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

	# -------------------------------------------------------------------------
	# JTAG USERCODE
	# -------------------------------------------------------------------------
	#
	set_property BITSTREAM.CONFIG.USERID 0xDEADBEEF [current_design]

	return
}
