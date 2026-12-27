#!/usr/bin/env bash
set -e

SIM_XSIM_DIR="$(pwd)"
AN_XSIM_REL="../../../pg047_sgmii_an/ip/build/export_sim/pg047_sgmii_an_phy/xsim"
FIX_XSIM_REL="../../../pg047_sgmii_fixed1g/ip/build/export_sim/pg047_sgmii_fixed1g_phy/xsim"
BD_XSIM_REL="bd_build/export_sim/system/xsim"

# Compile each exported IP/BD inside its own xsim directory so relative .prj paths resolve
for d in "$AN_XSIM_REL" "$FIX_XSIM_REL" "$BD_XSIM_REL"; do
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
cp "$BD_XSIM_REL/xsim.ini" "$SIM_XSIM_DIR/xsim.ini"
sed -i '/^xil_defaultlib=/d' "$SIM_XSIM_DIR/xsim.ini"
cat >> "$SIM_XSIM_DIR/xsim.ini" <<EOF
xil_defaultlib=$AN_XSIM_REL/xsim.dir/xil_defaultlib
xil_fixed1g_lib=$FIX_XSIM_REL/xsim.dir/xil_defaultlib
xil_bd_lib=$BD_XSIM_REL/xsim.dir/xil_defaultlib
EOF
