# Vivado 2025.2 XSIM GMII Simulation Guide

## Prerequisites
```bash
export PATH="\$(cygpath -u "\(XILINX_VIVADO")/bin:\)PATH"
```

## Available Tests
1. `gmii_single_frame_test` — Single 64-byte Ethernet frame @ 1000 Mbps (default).
2. `gmii_rand_frame_test` — 10 randomized Ethernet frames (46–256 bytes) @ 1000 Mbps.
3. `gmii_100m_rand_test` — 10 randomized Ethernet frames in 100 Mbps MII nibble mode.

## Commands (MinGW64)
```bash
make gui TEST=gmii_single_frame_test
make sim TEST=gmii_rand_frame_test
make regress
make clean
```
