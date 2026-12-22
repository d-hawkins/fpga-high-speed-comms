# Vivado 2025.2 XSIM Simulation Guide

This directory contains the build scripts, Tcl helpers, and documentation for running the AXI4-Stream UVM verification environment in **AMD Vivado 2025.2 XSIM** under Windows (MinGW64).

## Prerequisites

Add Vivado's `bin` directory to your MinGW64 `PATH` before running `make`:

```bash
export PATH="\$(cygpath -u "\(XILINX_VIVADO")/bin:\)PATH"
```

## Directory Contents

| File | Description |
| :--- | :--- |
| `Makefile` | MinGW64 `make` targets for `xvlog`/`xelab` compilation, GUI debugging, and batch regressions. |
| `run.tcl` | Batch simulation script (`run all; quit`). |
| `wave.tcl` | Adds `aclk`, `aresetn`, handshake, and payload/sideband signals to the XSIM waveform viewer. |
| `../compile.f` | Shared source and include filelist (`-i ../../agent`, `-i ../../tb`). |

## Available Tests

1. `axis_single_pkt_test` — Deterministic 4-beat packet with `TVALID` bubbles and idle bus randomization (default).
2. `axis_rand_pkt_test` — 8 randomized multi-beat packets with random `TVALID` stalls, per-beat `TREADY` delays, and idle bus randomization.
3. `axis_free_running_rdy_test` — 8 randomized multi-beat packets with free-running random `TREADY` toggling (40% duty cycle) independent of `TVALID`.

## Running Simulations (MinGW64)

Run all commands from inside `sim/xsim/`:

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
