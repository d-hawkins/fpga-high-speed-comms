# KCU105 PG047 SGMII Demo - Host Software & Hardware Bring-Up Utilities

This directory contains the Vivado Hardware Manager TclOO bring-up scripts and Windows host Layer-2 Ethernet test utilities for the **KCU105 PG047 1G SGMII Demo** (`EtherType 0x88B5`, 18-byte tunnel header).

## Contents

| File | Language | Description |
| :--- | :--- | :--- |
| `hw_bringup.tcl` | Tcl / TclOO | Vivado Hardware Manager JTAG-to-AXI driver classes (`Kcu105Board`, `MdioBus`, `AxisSgmiiBridge`) and CLI procedures (`kcu105_bringup`, `kcu105_hw_selftest`, `kcu105_status`, `kcu105_dump_stats`, `kcu105_set_speed`). |
| `eth_loopback_test.py` | Python 3 / Scapy | Functional Layer-2 tunnel loopback test with per-frame 32-bit sequence/payload integrity verification, duplicate/out-of-order detection, and XOFF/XON flow-control pacing. |
| `kcu105_eth_transport.cpp` | C++17 / Npcap `Packet.dll` | High-throughput Layer-2 bulk streaming benchmark using runtime-loaded Npcap (`PacketOpenAdapter`, `PacketSendPackets`, `PacketReceivePacket`) and a real-time RX thread with XOFF/XON pacing. |
| `Makefile` | GNU Make | Builds `kcu105_eth_transport.exe` using MSYS2/MINGW64 `g++` (`-O3 -std=c++17 -pthread -liphlpapi`). |

---

## Ethernet Tunnel Frame Format (`EtherType 0x88B5`)

Both host utilities construct and verify raw Layer-2 Ethernet frames matching `gmii_to_axis_rx` and `axis_to_gmii_tx`:

| Byte Offset | Field | Width | Description |
| :--- | :--- | :--- | :--- |
| `[0:5]` | Destination MAC | 6 B | FPGA MAC (`02:00:00:00:00:01` default) |
| `[6:11]` | Source MAC | 6 B | Host MAC (`02:00:00:00:00:02` default) |
| `[12:13]` | EtherType | 2 B | `0x88B5` (IEEE 802a Local Experimental EtherType 1) |
| `[14]` | Tunnel Flags | 1 B | `[0]=EOP`, `[1]=SOP`, `[2]=CTRL` (`0` = data, `1` = flow control), `[4:3]=CTRL_OP` (`01` = XOFF, `10` = XON) |
| `[15]` | Sequence Number | 1 B | Rolling 8-bit frame sequence counter (`0..255`) |
| `[16:17]` | Payload Length | 2 B | Big-endian `uint16` payload byte length (`46..1496`) |
| `[18:21]` | Frame Index | 4 B | Big-endian `uint32` frame ID embedded at start of payload body |
| `[22..]` | Payload + Pad | Variable | Random payload bytes (zero-padded to $\ge 60\text{ B}$ before FCS) |

---

## Prerequisites (Windows)

1. **Npcap** installed with **WinPcap API-compatible Mode** enabled (`C:\Windows\System32\Npcap\Packet.dll` and `wpcap.dll`).
2. **Python 3** with Scapy (`pip install scapy`) for `eth_loopback_test.py`.
3. **MSYS2 / MINGW64** (`g++` and `make`) for building `kcu105_eth_transport.exe`.
4. **KCU105 Hardware Initialized** via Vivado Hardware Manager Tcl Console:
   ```tcl
   source boards/xilinx/kcu105/pg047_sgmii_demo/sw/hw_bringup.tcl
   kcu105_bringup
   kcu105_hw_selftest
   ```

---

## 1. Python Scapy Loopback Verification (`eth_loopback_test.py`)

Best for **exhaustive per-frame payload integrity verification** (verifying every byte of every returned frame, sequence numbers, duplicates, and out-of-order delivery).

### Key Functions
* `build_tunnel_frames(...)`: Generates `count` Scapy `Ether / Raw` tunnel frames with embedded 32-bit frame IDs, rolling 8-bit sequence numbers, and variable or fixed payload sizes (`46..1496` bytes).
* `main()`: Starts a background `AsyncSniffer` filtered on `ether proto 0x88b5`, transmits frames via `sendp()` (default) or a persistent `conf.L2socket` (`--fast`), tracks incoming XOFF/XON control frames (`flags & 0x04`), and validates every returned frame against its expected payload.

### Example Usage
```bash
# List available Windows network adapters
python eth_loopback_test.py --list-ifaces

# Basic 32-frame functional verification
python eth_loopback_test.py --iface "Ethernet" --count 32

# Stress test with 2,000 frames using persistent L2socket
python eth_loopback_test.py --iface "Ethernet" --count 2000 --fast

# Fixed 1,400-byte payload burst
python eth_loopback_test.py --iface "Ethernet" --count 500 --payload 1400 --fast
```

---

## 2. High-Speed C++ Npcap Transport (`kcu105_eth_transport.cpp`)

Best for **high-throughput streaming benchmarks and sustained bulk data transfers** (e.g., filling DDR4 memory on the KCU105). Dynamically loads `Packet.dll` at runtime (no Npcap SDK headers required at compile time) and batches frames via `PacketSendPackets` while a `THREAD_PRIORITY_TIME_CRITICAL` RX thread drains `PacketReceivePacket` buffers and enforces XOFF/XON pacing.

### Key Functions & Structures
* `PacketApi::load()`: Dynamically loads `Packet.dll` from `%SystemRoot%\System32\Npcap` and resolves `PacketOpenAdapter`, `PacketSendPackets`, `PacketReceivePacket`, `PacketSetHwFilter`, `PacketSetLoopbackBehavior`, and buffer management entry points.
* `enumerate_adapters()`: Correlates Windows IP Helper friendly adapter names (e.g., `"Ethernet"`) and descriptions (e.g., `"Intel(R) Ethernet Connection (22) I219-LM"`) with Npcap `\Device\NPF_{GUID}` device paths.
* `build_frame(...)`: Constructs raw 18-byte-header Layer-2 tunnel frames (`0x88B5`) with embedded 32-bit frame IDs and minimum-frame padding.
* `main()`: Opens dedicated TX and RX adapter handles (`NPF_DISABLE_LOOPBACK` enabled on RX), spawns the concurrent RX/XOFF-monitor thread, transmits batches of `dump_bpf_hdr`-prefixed frames via `PacketSendPackets` with optional microsecond spin-pacing (`--pace-us`), and reports TX/loopback wire throughput.

### Building
```bash
cd boards/xilinx/kcu105/pg047_sgmii_demo/sw
make
```

### Example Usage
```bash
# List Windows friendly names, NPF device GUIDs, and NIC descriptions
./kcu105_eth_transport.exe --list-ifaces

# Lossless full-duplex loopback benchmark (~268 Mbps TX / ~211 Mbps loopback)
./kcu105_eth_transport.exe --iface "Ethernet" --frames 2000 --payload 1400 --batch 16 --pace-us 100

# Maximum-rate unidirectional burst test (~550+ Mbps into 32 KB FPGA RX FIFO)
./kcu105_eth_transport.exe --iface "Ethernet" --mb 32 --payload 1400 --batch 64
```
