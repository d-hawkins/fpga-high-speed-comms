#!/usr/bin/env bash
set -e

AN_XSIM_DIR="../../../../../boards/xilinx/kcu105/pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/xsim"
FIX_XSIM_DIR="../../../../../boards/xilinx/kcu105/pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim"

for d in "$AN_XSIM_DIR" "$FIX_XSIM_DIR"; do
  if [ ! -d "$d" ]; then
    echo "ERROR: $d not found. Run 'make ip' first to generate both PG047 IPs."
    exit 1
  fi
done

for d in "$AN_XSIM_DIR" "$FIX_XSIM_DIR"; do
  if [ -f "$d/vhdl.prj" ]; then
    xvhdl -m64 --relax -prj "$d/vhdl.prj"
  fi
  if [ -f "$d/vlog.prj" ]; then
    xvlog -m64 --relax -prj "$d/vlog.prj"
  fi
done
