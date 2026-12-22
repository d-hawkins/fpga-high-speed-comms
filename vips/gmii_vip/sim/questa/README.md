# QuestaSim 2023.4 GMII Simulation Guide

## Directory Contents
* `Makefile` — MinGW64 targets (`gui`, `sim`, `regress`, `clean`).
* `run.do` — Maps `mtiUvm` to UVM 1.2 in a local `modelsim.ini`, compiles `../compile.f`, and runs `vsim`.
* `wave.do` — Waveform configuration for `clk`, `clk_en`, `rst_n`, `en`, `er`, and `data`.
* `../compile.f` — Shared source list.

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
