#!/usr/bin/env python3
"""
eth_loopback_test.py

Sends 18-byte header Ethernet Tunnel frames (EtherType 0x88B5) to the KCU105
PG047 SGMII Demo and verifies the looped-back frames in parallel using Scapy.

Requirements:
  pip install scapy
  (On Windows, install Npcap with "WinPcap API-compatible Mode" enabled.)

Usage:
  python eth_loopback_test.py --iface "Ethernet" --count 32
  python eth_loopback_test.py --iface "Ethernet" --count 2000 --inter 0
  python eth_loopback_test.py --iface "Ethernet" --count 10000 --payload 1400 --fast
  python eth_loopback_test.py --list-ifaces
"""

import argparse
import os
import struct
import threading
import time
from collections import Counter
from typing import Dict, List, Optional

from scapy.all import AsyncSniffer, Ether, Raw, conf, get_if_list, sendp

# Default MACs matching axis_gmii_bridge_regs.sv reset defaults
FPGA_LOCAL_MAC = "02:00:00:00:00:01"
HOST_REMOTE_MAC = "02:00:00:00:00:02"
TUNNEL_ETHERTYPE = 0x88B5

# Tunnel flags (SOP=1, EOP=1 for single-frame packets)
FLAG_SOP_EOP = 0x03


def build_tunnel_frames(
    count: int,
    dst_mac: str = FPGA_LOCAL_MAC,
    src_mac: str = HOST_REMOTE_MAC,
    min_payload: int = 46,
    max_payload: int = 1400,
    fixed_payload: Optional[int] = None,
) -> List[Ether]:
    """
    Constructs Ethernet Tunnel frames matching gmii_to_axis_rx / axis_to_gmii_tx:
      Bytes [0:6]   : Destination MAC (FPGA cfg_local_mac)
      Bytes [6:12]  : Source MAC      (Host cfg_remote_mac)
      Bytes [12:14] : EtherType       (0x88B5)
      Byte  [14]    : Flags           (0x03 = SOP | EOP)
      Byte  [15]    : Sequence Number (0..255)
      Bytes [16:18] : Payload Length  (big-endian uint16)
      Bytes [18:22] : 32-bit Frame Index (for unique stress-test matching)
      Bytes [22:..] : Random Payload + zero-padding to >= 42 bytes after subheader
    """
    frames: List[Ether] = []
    span = max(1, max_payload - min_payload)

    for i in range(count):
        seq_num = i & 0xFF
        if fixed_payload is not None:
            plen = fixed_payload
        else:
            plen = max(min_payload, 46) + ((i * 73) % span)
        body = struct.pack("!I", i) + os.urandom(plen - 4)

        pad_len = max(0, 42 - plen)
        tunnel_hdr = struct.pack("!BBH", FLAG_SOP_EOP, seq_num, plen)
        wire_payload = tunnel_hdr + body + (b"\x00" * pad_len)

        pkt = (
            Ether(dst=dst_mac, src=src_mac, type=TUNNEL_ETHERTYPE)
            / Raw(load=wire_payload)
        )
        frames.append(pkt)

    return frames

def main() -> int:
    parser = argparse.ArgumentParser(
        description="Parallel Scapy Ethernet loopback test for KCU105 PG047 SGMII Demo"
    )
    parser.add_argument(
        "-i", "--iface", help="Host network interface name connected to KCU105 RJ45"
    )
    parser.add_argument(
        "-c", "--count", type=int, default=32, help="Number of frames to send (default: 32)"
    )
    parser.add_argument(
        "--mb", type=float, default=0.0, help="Target megabytes of payload to stream (overrides --count)"
    )
    parser.add_argument(
        "--payload", type=int, default=None, help="Fixed payload size in bytes (46..1496)"
    )
    parser.add_argument(
        "--fast", action="store_true", help="Use pre-serialized raw L2socket.send() for high throughput"
    )
    parser.add_argument(
        "--inter", type=float, default=0.001, help="Inter-packet gap in seconds (default: 0.001)"
    )
    parser.add_argument(
        "--timeout", type=float, default=5.0, help="Post-TX receive drain timeout in seconds (default: 5.0)"
    )
    parser.add_argument(
        "--list-ifaces", action="store_true", help="List available network interfaces and exit"
    )
    args = parser.parse_args()

    if args.list_ifaces:
        for idx, name in enumerate(get_if_list()):
            print(f"[{idx}] {name}")
        return 0

    if not args.iface:
        parser.error("--iface is required (use --list-ifaces to inspect interface names)")

    if args.payload is not None and not (46 <= args.payload <= 1496):
        parser.error("--payload must be between 46 and 1496 bytes")

    count = args.count
    if args.mb > 0.0:
        avg_plen = args.payload if args.payload is not None else 723
        count = max(1, int((args.mb * 1e6) / avg_plen))

    tx_frames = build_tunnel_frames(count, fixed_payload=args.payload)
    raw_frames = [bytes(p) for p in tx_frames]
    total_wire_bytes = sum(len(r) + 4 for r in raw_frames)  # +4B Ethernet FCS

    expected_by_idx: Dict[int, bytes] = {
        idx: bytes(pkt[Raw].load) for idx, pkt in enumerate(tx_frames)
    }

    rx_lock = threading.Lock()
    rx_records: List[tuple] = []
    all_received = threading.Event()
    tx_paused = threading.Event()
    xoff_cnt = [0]
    xon_cnt = [0]
    t_last_rx = [0.0]

    def on_rx(pkt) -> None:
        if not pkt.haslayer(Ether) or not pkt.haslayer(Raw):
            return
        eth = pkt[Ether]
        if eth.type != TUNNEL_ETHERTYPE:
            return
        if eth.src.lower() != FPGA_LOCAL_MAC or eth.dst.lower() != HOST_REMOTE_MAC:
            return

        payload = bytes(pkt[Raw].load)
        if len(payload) >= 4 and (payload[0] & 0x04) != 0:
            ctrl_op = (payload[0] >> 3) & 0x03
            if ctrl_op == 0x01:
                tx_paused.set()
                xoff_cnt[0] += 1
            elif ctrl_op == 0x02:
                tx_paused.clear()
                xon_cnt[0] += 1
            return

        with rx_lock:
            rx_records.append((eth.src.lower(), eth.dst.lower(), payload))
            t_last_rx[0] = time.monotonic()
            if len(rx_records) >= count:
                all_received.set()

    # 1. Start background sniffer BEFORE transmitting
    sniffer = AsyncSniffer(
        iface=args.iface,
        filter=f"ether proto 0x{TUNNEL_ETHERTYPE:04x}",
        prn=on_rx,
        store=False,
    )
    sniffer.start()
    time.sleep(0.15)

    # 2. Transmit all frames in parallel with the active sniffer
    mode_str = "L2socket fast" if args.fast else "sendp"
    print(f"Sending {count} tunnel frames ({total_wire_bytes / 1e6:.2f} MB) on '{args.iface}' [{mode_str}]...")
    t0 = time.monotonic()
    if args.fast:
        sock = conf.L2socket(iface=args.iface)
        try:
            for pkt in tx_frames:
                while tx_paused.is_set():
                    time.sleep(0.0001)
                sock.send(pkt)
        finally:
            sock.close()
    else:
        sendp(tx_frames, iface=args.iface, inter=args.inter, verbose=False)
    tx_elapsed = time.monotonic() - t0

    # 3. Wait for all looped-back frames to arrive
    all_received.wait(timeout=args.timeout)
    sniffer.stop()

    with rx_lock:
        captured = list(rx_records)
        end_time = t_last_rx[0] if t_last_rx[0] > t0 else (t0 + tx_elapsed)

    # 4. Verify each captured frame by its embedded 32-bit frame index
    passed = 0
    failed = 0
    out_of_order = 0
    max_seen_idx = -1
    seen_indices: Counter = Counter()

    for rx_src, rx_dst, rx_payload in captured:
        if len(rx_payload) < 8:
            failed += 1
            continue
        frame_idx = struct.unpack("!I", rx_payload[4:8])[0]
        if frame_idx < max_seen_idx:
            out_of_order += 1
        else:
            max_seen_idx = frame_idx
        seen_indices[frame_idx] += 1

        exp_payload = expected_by_idx.get(frame_idx)
        if exp_payload is None:
            failed += 1
            print(f"[FAIL] Unexpected frame_idx={frame_idx}")
            continue

        rx_trimmed = rx_payload[: len(exp_payload)]
        header_and_body_ok = (
            rx_trimmed[0] == exp_payload[0]
            and rx_trimmed[2:] == exp_payload[2:]
        )
        if rx_src == FPGA_LOCAL_MAC and rx_dst == HOST_REMOTE_MAC and header_and_body_ok:
            passed += 1

    duplicates = sum(cnt - 1 for cnt in seen_indices.values() if cnt > 1)
    missing = len(set(expected_by_idx.keys()) - set(seen_indices.keys()))
    rtt_elapsed = max(1e-6, end_time - t0)
    mbps = (total_wire_bytes * 8.0) / (rtt_elapsed * 1e6)
    pps = len(captured) / rtt_elapsed

    print(
        f"Loopback Summary: Sent={count}, Received={len(captured)}, "
        f"Passed={passed}, Failed={failed}, Missing={missing}, "
        f"Duplicates={duplicates}, OutOfOrder={out_of_order}, "
        f"XOFF={xoff_cnt[0]}, XON={xon_cnt[0]}"
    )
    print(
        f"Throughput: {pps:,.0f} pps | {mbps:.2f} Mbps "
        f"(TX={tx_elapsed*1000:.1f} ms, Total={rtt_elapsed*1000:.1f} ms)"
    )

    return 0 if (failed == 0 and missing == 0 and duplicates == 0) else 1


if __name__ == "__main__":
    raise SystemExit(main())
