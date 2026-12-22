# Vivado 2025.2 XSIM SGMII Simulation Guide

## Prerequisites
```bash
export PATH="\$(cygpath -u "\(XILINX_VIVADO")/bin:\)PATH"
```

## Available Tests
1. `sgmii_single_frame_test` — Single 64-byte Ethernet frame @ 1000 Mbps with SGMII Auto-Negotiation enabled (default).
2. `sgmii_no_an_test` — Single 64-byte Ethernet frame @ 1000 Mbps with Auto-Negotiation disabled (`enable_an = 0`).
3. `sgmii_rand_frame_test` — 8 randomized Ethernet frames @ 1000 Mbps.
4. `sgmii_100m_rand_test` — 4 randomized Ethernet frames @ 100 Mbps (`10x` symbol replication).

## Commands (MinGW64)
```bash
make gui TEST=sgmii_single_frame_test
make sim TEST=sgmii_rand_frame_test
make regress
make clean
```
