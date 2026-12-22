#!/usr/bin/env bash
set -e

EXPORT_XSIM_DIR="../../ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim"

if [ ! -d "$EXPORT_XSIM_DIR" ]; then
  echo "ERROR: $EXPORT_XSIM_DIR not found. Run 'make ip' first to generate the PG047 IP."
  exit 1
fi

if [ -f "$EXPORT_XSIM_DIR/vhdl.prj" ]; then
  xvhdl -m64 --relax -prj "$EXPORT_XSIM_DIR/vhdl.prj"
fi

if [ -f "$EXPORT_XSIM_DIR/vlog.prj" ]; then
  xvlog -m64 --relax -prj "$EXPORT_XSIM_DIR/vlog.prj"
fi
