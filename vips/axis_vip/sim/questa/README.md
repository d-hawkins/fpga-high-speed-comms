# QuestaSim 2023.4 Simulation Guide

This directory contains the build scripts, waveform layout, and documentation for running the AXI4-Stream UVM verification environment in **QuestaSim 2023.4** under Windows (MinGW64).

## Directory Contents

| File | Description |
| :--- | :--- |
| `Makefile` | MinGW64 `make` targets for GUI debugging, single batch runs, and full regressions. |
| `run.do` | Creates `work`, maps `mtiUvm` to `$MODEL_TECH/../uvm-1.2` in a local `modelsim.ini`, compiles `../compile.f`, and runs `vsim`. |
| `wave.do` | Groups `aclk`, `aresetn`, handshake (`tvalid`, `tready`, `tlast`), and payload/sideband signals. |
| `../compile.f` | Shared source and include filelist (`-i ../../agent`, `-i ../../tb`). |

## Available Tests

1. `axis_single_pkt_test` — Deterministic 4-beat packet with `TVALID` bubbles and idle bus randomization (default).
2. `axis_rand_pkt_test` — 8 randomized multi-beat packets with random `TVALID` stalls, per-beat `TREADY` delays, and idle bus randomization.
3. `axis_free_running_rdy_test` — 8 randomized multi-beat packets with free-running random `TREADY` toggling (40% duty cycle) independent of `TVALID`.

## Running Simulations (MinGW64)

Run all commands from inside `sim/questa/`:

* **Interactive GUI Mode:**
  ```bash
  make gui TEST=axis_single_pkt_test
  ```
* **Single Batch Test:**
  ```bash
  make sim TEST=axis_rand_pkt_test
  ```
* **Full Regression:**
  ```bash
  make regress
  ```
* **Clean Generated Build Artifacts:**
  ```bash
  make clean
  ```
