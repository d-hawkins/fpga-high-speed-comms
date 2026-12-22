# MDIO UVM VIP — QuestaSim 2023.4 Simulation Guide (Windows)

This directory contains the compile filelist, waveform configuration, Questa Tcl script, and MinGW64 `Makefile` for running the MDIO UVM verification environment under **QuestaSim 2023.4** on Windows.

---

## 1. UVM 1.2 & `modelsim.ini` Best Practice

* **Why UVM 1.2:** QuestaSim 2023.4 includes precompiled UVM 1.1d, UVM 1.2, and IEEE 1800.2 libraries under `$MODEL_TECH/../`. Mapping `mtiUvm` to **`uvm-1.2`** ensures cross-simulator parity with **AMD Vivado 2025.2 XSIM** (which defaults to UVM 1.2) without needing `#ifdef` version guards.
* **Local `modelsim.ini` via `vmap`:** Because the master `modelsim.ini` in your QuestaSim installation directory is read-only, `run.do` executes:
  ```tcl
  vmap mtiUvm [file normalize "$::env(MODEL_TECH)/../uvm-1.2"]
  ```
  This automatically copies `modelsim.ini` into your local `sim/` working folder, maps `mtiUvm` to UVM 1.2 (including its precompiled UVM DPI library), and resolves `uvm_pkg` cleanly without hardcoding `-L` paths in your compile commands.

---

## 2. Directory Contents

| File | Purpose |
| :--- | :--- |
| **`compile.f`** | Simulator-independent filelist specifying `+incdir+../agent`, `+incdir+../tb`, and compilation order (`mdio_pkg.sv` -> `mdio_if.sv` -> `mdio_tb_pkg.sv` -> `tb_top.sv`). |
| **`wave.do`** | Pre-configures the QuestaSim Wave window with dividers for **MDIO Bus Pins** (`rst_n`, `mdc`, `mdio`), **Master Driver Control**, and **Slave Driver Control** so tri-state turnaround transitions (`Z` -> `0` -> data) are easy to inspect. |
| **`run.do`** | Questa Tcl script that creates `work`, maps `mtiUvm` to UVM 1.2, compiles `compile.f`, launches `vsim -voptargs=+acc` with `+UVM_TESTNAME`, loads `wave.do` when in GUI mode, and runs the simulation. |
| **`Makefile`** | MinGW64 `make` wrapper supporting interactive GUI debugging, single batch runs, full multi-test regressions, and cleanup. |

---

## 3. Running Simulations (MinGW64 Shell)

Open a MinGW64 terminal, `cd` into the `sim/` directory, and use any of the targets below (ensure QuestaSim's `win64` bin directory is in your `PATH`):

### Interactive GUI Mode (with Waveforms)
Launches the QuestaSim GUI, compiles the design, loads `wave.do`, runs the selected test, and zooms the waveform window to fit:
```bash
make gui TEST=mdio_c22_single_test
```

### Single Test in Batch Mode
Runs headless (`vsim -c`) and writes the transcript to `<TEST>.log`:
```bash
make sim TEST=mdio_c22_rand_test
```

### Full Regression Suite
Runs all four tests sequentially in batch mode, saves individual `.log` files, and prints a `[PASS]` / `[FAIL]` summary table:
```bash
make regress
```

### Clean Build Artifacts
Removes `work/`, the local `modelsim.ini`, `transcript`, `.wlf`, and `.log` files:
```bash
make clean
```

---

## 4. Available Tests

| Test Name | Description |
| :--- | :--- |
| **`mdio_c22_single_test`** | *(Default)* Runs one deterministic Clause 22 write (`PHY=0x01`, `REG=0x02`, `DATA=0xA55A`) followed by a single readback for waveform bring-up. |
| **`mdio_c45_single_test`** | Runs one deterministic Clause 45 Address + Write (`PRT=0x03`, `DEV=0x01`, `ADDR=0x1234`, `DATA=0x5AA5`) followed by an Address + Readback. |
| **`mdio_c22_rand_test`** | Writes random 16-bit values to 10 random Clause 22 `{PHY, REG}` registers and reads them all back through the scoreboard. |
| **`mdio_c45_rand_test`** | Writes random 16-bit values to 10 random Clause 45 `{PRT, DEV, ADDR}` registers and reads them all back through the scoreboard. |

---

## 5. Running Directly Inside the QuestaSim GUI Console

If you already have the QuestaSim GUI open with its working directory set to `sim/`, you can run or re-run any test directly from the Tcl transcript prompt without restarting the GUI:
```tcl
do run.do mdio_c45_single_test
```
