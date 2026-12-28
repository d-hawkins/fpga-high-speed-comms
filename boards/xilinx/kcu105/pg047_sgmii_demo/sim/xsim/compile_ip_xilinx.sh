#!/usr/bin/env bash
set -e

SIM_XSIM_DIR="$(pwd)"
AN1_BASE="../../vivado/build/an1/export_sim"
AN0_BASE="../../vivado/build/an0/export_sim"

# Compile each Vivado-exported IP and BD inside its own xsim directory
for d in "$AN1_BASE"/*/xsim "$AN0_BASE"/*/xsim; do
  [ -d "$d" ] || continue
  cd "$SIM_XSIM_DIR/$d"
  if [ -f "vhdl.prj" ]; then
    xvhdl -m64 --relax -prj vhdl.prj
  fi
  if [ -f "vlog.prj" ]; then
    xvlog -m64 --relax -L xilinx_vip -prj vlog.prj
  fi
  cd "$SIM_XSIM_DIR"
done

# Inherit Vivado's precompiled library mappings, then map the 3 local IP/BD libraries via relative paths
cp "$AN1_BASE/system/xsim/xsim.ini" "$SIM_XSIM_DIR/xsim.ini"
sed -i '/^xil_defaultlib=/d' "$SIM_XSIM_DIR/xsim.ini"
cat >> "$SIM_XSIM_DIR/xsim.ini" <<EOF
xil_defaultlib=$AN1_BASE/pg047_sgmii_an_phy/xsim/xsim.dir/xil_defaultlib
xil_fixed1g_lib=$AN0_BASE/pg047_sgmii_fixed1g_phy/xsim/xsim.dir/xil_defaultlib
xil_bd_lib=$AN1_BASE/system/xsim/xsim.dir/xil_defaultlib
EOF
