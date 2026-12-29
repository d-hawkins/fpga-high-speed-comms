# KCU105 PG047 SGMII + DDR4 Software & Bring-Up Utilities

This directory contains the hardware bring-up scripts, host Layer-2 Ethernet utility, and Python pattern generator/verifier for the **KCU105 PG047 SGMII + DDR4** design (`boards/xilinx/kcu105/pg047_sgmii_ddr4`):

* **`hw_bringup.tcl`**: Vivado Hardware Manager TclOO bring-up and self-test suite (configures the Marvell 88E1111 PHY over MDIO, checks SGMII link status, and verifies DDR4 MIG calibration via `GPIO status[17]`).
* **`kcu105_ddr4_app.cpp` / `Makefile`**: High-speed Windows C++ host application using Npcap (`Packet.dll`) to read, write, and verify the KCU105 2 GB DDR4 SODIMM (`0x0000_0000`-`0x7FFF_FFFF`) over raw Layer-2 Ethernet frames (`EtherType 0x88B5`).
* **`kcu105_ddr4_gen.py`**: Standalone Python utility to generate or verify binary test files using the exact same `inc` and 32-bit Galois LFSR `prbs` generators as `kcu105_ddr4_app.exe`.

---

## 1. Prerequisites

* **Hardware**: Xilinx KCU105 board programmed with the `pg047_sgmii_ddr4` bitstream (`vivado/build/an1/kcu105.bit` or `an0/kcu105.bit`), connected via JTAG USB and 1G RJ45 Ethernet to the host PC.
* **Host Drivers & Compiler**:
  * [Npcap](https://npcap.com) installed on Windows (with WinPcap API-compatible mode enabled).
  * MSYS2 / MinGW-w64 `g++` (`C++17` with `-pthread` and `-liphlpapi`).
  * Python 3 (optional, for `kcu105_ddr4_gen.py`).

---

## 2. Building `kcu105_ddr4_app.exe`

```bash
cd boards/xilinx/kcu105/pg047_sgmii_ddr4/sw
make
```

---

## 3. Hardware Bring-Up (`hw_bringup.tcl`)

After programming the FPGA in Vivado Hardware Manager, open the **Tcl Console** and run:

```tcl
source -notrace ../sw/hw_bringup.tcl
kcu105_bringup
kcu105_hw_selftest
```

`kcu105_bringup` releases the Marvell 88E1111 PHY from reset, auto-detects `ENABLE_AN` from the SGMII bridge (`0x303C[31]`), configures SGMII auto-negotiation, and reports both SGMII link status and DDR4 calibration status (`status[17] == 1`).

Additional interactive Tcl commands:
* `kcu105_status`: Display GPIO status (`ddr4_calib`, `eth_reset_n`), SGMII link status, Marvell PHY registers, and bridge counters.
* `kcu105_set_speed <1000|100|10>`: Change advertised copper link speed and restart auto-negotiation.
* `kcu105_dump_stats` / `kcu105_clear_stats`: Inspect or reset SGMII bridge packet counters.
* `kcu105_phy_dump`: Dump Marvell 88E1111 (and PG047 PCS/PMA when `ENABLE_AN=1`) MDIO registers.

---

## 4. Host DDR4 Read/Write/Verify (`kcu105_ddr4_app.exe`)

### Command-Line Options

```text
Usage:
  kcu105_ddr4_app.exe --list-ifaces
  kcu105_ddr4_app.exe --iface <name> --status
  kcu105_ddr4_app.exe --iface <name> --write --addr <offset> [--len <bytes> --pattern <inc|prbs> [--seed <val>] | --file <in.bin>] [--window <1..255>]
  kcu105_ddr4_app.exe --iface <name> --read  --addr <offset> [--len <bytes> [--pattern <inc|prbs> [--seed <val>]]] [--file <exp.bin>] [--out <dump.bin>] [--window <1..255>]
```

* `--list-ifaces`: Enumerate available Npcap network interfaces.
* `-i, --iface <name>`: Select network interface by friendly name (e.g. `"Ethernet"`), adapter description substring, or `\Device\NPF_{GUID}`.
* `--status`: Send a tunnel `STATUS_REQ` (`0x03`) frame to verify Layer-2 tunnel reachability.
* `--write`: Write data to KCU105 DDR4 (`0x00000000`-`0x7FFFFFFF`), automatically chunked into 1472-byte single-frame tunnel packets (`MAX_PAYLOAD_BYTES = 1472`).
* `--read`: Read data from KCU105 DDR4, optionally verifying against a deterministic pattern or expected binary file, and/or dumping to `--out`.
* `--addr <offset>`: DDR4 byte start address (decimal or `0x`-prefixed hex, default `0`).
* `--len <bytes>`: Transfer byte length (decimal or `0x`-prefixed hex).
* `--pattern <inc|prbs>`: Built-in deterministic pattern generator (`inc` incrementing byte counter, or `prbs` 32-bit Galois LFSR).
* `--seed <val>`: Initial seed/offset for `--pattern` (default `0x0000ACE1`).
* `--file <path>`: Binary file to write to DDR4 (`--write`) or compare against (`--read`).
* `--out <path>`: Binary output file to save data read from DDR4 (`--read`).
* `--window <1..255>`: Maximum concurrent pipelined tunnel requests in flight (default `64`).

### Example Session (KCU105 Hardware)

1. **Discover the Ethernet adapter name:**
   ```bash
   $ ./kcu105_ddr4_app.exe --list-ifaces
   [0] ""  \Device\NPF_Loopback  ()
   ...
   [9] "Ethernet"  \Device\NPF_{C54FF420-8B6A-471E-9D0F-F6345080488D}  (Intel(R) Ethernet Connection (22) I219-LM)
   ```

2. **Verify tunnel reachability:**
   ```bash
   $ ./kcu105_ddr4_app.exe --iface "Ethernet" --status
   Tunnel STATUS_REQ OK on "Ethernet" (echo addr=0x0)
   ```

3. **Write and verify a 64 KB PRBS buffer in DDR4 (`0x00001000`):**
   ```bash
   $ ./kcu105_ddr4_app.exe --iface "Ethernet" --write --addr 0x00001000 --len 65536 --pattern prbs --seed 0x1234 --window 1
   Writing 65536 bytes to DDR4 @ 0x1000 (window=1)...
   Write complete: 65536 bytes in 45 frames (21.28 ms, 24.63 Mbps, retries=0, XOFF=0)

   $ ./kcu105_ddr4_app.exe --iface "Ethernet" --read  --addr 0x00001000 --len 65536 --pattern prbs --seed 0x1234 --window 1
   Reading 65536 bytes from DDR4 @ 0x1000 (window=1)...
   Read complete:  65536 bytes in 45 frames (17.50 ms, 29.95 Mbps, retries=0)
   Verify PASS: all 65536 bytes matched!
   ```

4. **Write a binary file generated by Python/MATLAB and verify/dump readback (`kcu105_ddr4_gen.py`):**
   ```bash
   # 1. Generate a 16 MB binary file with Python
   python3 kcu105_ddr4_gen.py --generate tx_16mb.bin --len 0x01000000 --pattern prbs --seed 0x1234
   Generating 16777216 bytes (16.777 MB) pattern=prbs seed=0x00001234...
   Wrote 'tx_16mb.bin' (16777216 bytes).

   # 2. Write tx_16mb.bin to DDR4 (stop-and-wait --window 1 baseline shown; default --window 64 is ~11x faster)
   ./kcu105_ddr4_app.exe --iface "Ethernet" --write --addr 0x00000000 --file tx_16mb.bin --window 1
   Write complete: 16777216 bytes in 11398 frames (3538.57 ms, 37.93 Mbps, XOFF=0)

   # 3. Read back the DDR4 into rx_16mb.bin
   ./kcu105_ddr4_app.exe --iface "Ethernet" --read  --addr 0x00000000 --len 0x01000000 --out rx_16mb.bin --window 1
   Reading 16777216 bytes from DDR4 @ 0x0...
   Read complete:  16777216 bytes in 11398 frames (3669.66 ms, 36.58 Mbps)
   Saved readback data to 'rx_16mb.bin'
   
   # 4. Verify rx_16mb.bin independently with Python
   python3 kcu105_ddr4_gen.py --verify rx_16mb.bin --pattern prbs --seed 0x1234
   Verifying 16777216 bytes in 'rx_16mb.bin' against pattern=prbs seed=0x00001234...
   Verify PASS: all 16777216 bytes matched!
   ```

---

## 5. Pipelined Multi-Tag Windowing (`--window`)

In stop-and-wait mode (`--window 1`), each 1472-byte frame waits for a full host-to-FPGA round-trip latency before sending the next packet (~25-38 Mbps). By default (`--window 64`), `kcu105_ddr4_app.exe` keeps up to **64 concurrent requests in flight** using distinct 8-bit tunnel `tag` values (`1..255`):

* **Bulk Npcap Transmit**: All available sliding-window packets are packed into a single `PacketSendPackets` bulk buffer (`16B dump_bpf_hdr` + frame) to amortize kernel transitions.
* **Out-of-Order Tag Demux & Zero-Copy Placement**: The background RX thread matches each returning `WRITE_RESP` / `READ_RESP` by `tag`, places read payloads directly at their target byte offset in memory, frees the tag slot for the next chunk, and honors hardware `XOFF`/`XON` flow-control frames.
* **Automatic Timeout Retransmission**: Any in-flight tag unacknowledged after 250 ms is automatically re-queued, ensuring reliable transfers across multi-megabyte or full 2 GB DDR4 sweeps.

### Pipelined Throughput Benchmark (16 MB Transfer on KCU105 Hardware)

```bash
$ ./kcu105_ddr4_app.exe --iface "Ethernet" --write --addr 0 --len 16777216 --pattern prbs --window 64
Writing 16777216 bytes to DDR4 @ 0x0 (window=64)...
Write complete: 16777216 bytes in 11398 frames (313.85 ms, 427.66 Mbps, retries=0, XOFF=0)

$ ./kcu105_ddr4_app.exe --iface "Ethernet" --read --addr 0 --len 16777216 --pattern prbs --window 64
Reading 16777216 bytes from DDR4 @ 0x0 (window=64)...
Read complete:  16777216 bytes in 11398 frames (233.09 ms, 575.82 Mbps, retries=0)
Verify PASS: all 16777216 bytes matched!
```

### Pipelined Throughput Benchmark (2 GB Transfer on KCU105 Hardware)

```bash
# KCU105 Tcl hardware status after power-on and configuration
tcl> kcu105_status
Board GPIO (0x0008): status=0x0003015A (PB=0x00, SW=0x0, ddr4_calib=1, eth_reset_n=1, ctrl_lb=0x015A)
SGMII Link (0x303C): ENABLE_AN=1, status_vector=0x388B (link_up=1, sync=1)
PHY @ addr 7: BMCR=0x1140  BMSR=0x7969  PHYID=0x0141_0CC2
  AN_ADV=0x01E1  AN_LPA=0xCDE1  1000BT_CTRL=0x0300  1000BT_STAT=0x7800
  PSSR(Reg17)=0xBC40 -> Copper Link=1, Speed=1000M, Duplex=Full
AXIS-SGMII Bridge @ 0x00003000:
  CTRL=0x00000007  STATUS=0x00000028  LINK_INFO=0x8001388B (ENABLE_AN=1, AN_IRQ=1, status_vector=0x388B)
  TX_PKT=0  RX_PKT=0
  DROPS: CRC=0  MAC=15  TYPE=0  SEQ_ERR=0  FLOW(RX=0, TX=0)

# Perform the 2GB write
$ ./kcu105_ddr4_app.exe --iface "Ethernet" --write --addr 0x00000000 --len 0x80000000 --pattern prbs --seed 0x1234 --window 64
Writing 2147483648 bytes to DDR4 @ 0x0 (window=64)...
Write complete: 2147483648 bytes in 1458889 frames (23859.01 ms, 720.06 Mbps, retries=0, XOFF=0)

# KCU105 Tcl hardware status after the write
tcl> kcu105_status
Board GPIO (0x0008): status=0x0003015A (PB=0x00, SW=0x0, ddr4_calib=1, eth_reset_n=1, ctrl_lb=0x015A)
SGMII Link (0x303C): ENABLE_AN=1, status_vector=0x388B (link_up=1, sync=1)
PHY @ addr 7: BMCR=0x1140  BMSR=0x796D  PHYID=0x0141_0CC2
  AN_ADV=0x01E1  AN_LPA=0xCDE1  1000BT_CTRL=0x0300  1000BT_STAT=0x7800
  PSSR(Reg17)=0xAC40 -> Copper Link=1, Speed=1000M, Duplex=Full
AXIS-SGMII Bridge @ 0x00003000:
  CTRL=0x00000007  STATUS=0x00000028  LINK_INFO=0x8001388B (ENABLE_AN=1, AN_IRQ=1, status_vector=0x388B)
  TX_PKT=1458889  RX_PKT=1458889
  DROPS: CRC=0  MAC=60  TYPE=0  SEQ_ERR=0  FLOW(RX=0, TX=0)

# Perform the 2GB read
$ ./kcu105_ddr4_app.exe --iface "Ethernet" --read  --addr 0x00000000 --len 0x80000000 --pattern prbs --seed 0x1234 --window 64
Reading 2147483648 bytes from DDR4 @ 0x0 (window=64)...
Read complete:  2147483648 bytes in 1458889 frames (22537.17 ms, 762.29 Mbps, retries=0)
Verify PASS: all 2147483648 bytes matched!

# KCU105 Tcl hardware status after the read
Board GPIO (0x0008): status=0x0003015A (PB=0x00, SW=0x0, ddr4_calib=1, eth_reset_n=1, ctrl_lb=0x015A)
SGMII Link (0x303C): ENABLE_AN=1, status_vector=0x388B (link_up=1, sync=1)
PHY @ addr 7: BMCR=0x1140  BMSR=0x796D  PHYID=0x0141_0CC2
  AN_ADV=0x01E1  AN_LPA=0xCDE1  1000BT_CTRL=0x0300  1000BT_STAT=0x7800
  PSSR(Reg17)=0xAC40 -> Copper Link=1, Speed=1000M, Duplex=Full
AXIS-SGMII Bridge @ 0x00003000:
  CTRL=0x00000007  STATUS=0x00000028  LINK_INFO=0x8001388B (ENABLE_AN=1, AN_IRQ=1, status_vector=0x388B)
  TX_PKT=2917778  RX_PKT=2917778
  DROPS: CRC=0  MAC=90  TYPE=0  SEQ_ERR=1  FLOW(RX=0, TX=0)
```

> **Note:** The sequence error counter incremented once between the two separate commands (`SEQ_ERR=1`) because `TunnelSession` initializes `next_seq = 0` at the start of each `kcu105_ddr4_app.exe` invocation, whereas the FPGA bridge retains the last `seq_num` (`(1458889 - 1) & 0xFF = 0x58`) from the preceding `--write` run. Consequently, the first packet of the separate `--read` process (`seq=0` instead of `0x59`) increments `SEQ_ERR` once. Because `SEQ_ERR` is a non-dropping diagnostic counter, all frames are still processed (`RX_PKT=2917778`, matching `2 × 1458889`).
