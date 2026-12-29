#!/usr/bin/env python3
"""Generate or verify binary DDR4 test files matching kcu105_ddr4_app.cpp ('inc' or 'prbs')."""

import argparse
import os
import sys


def parse_int(val: str) -> int:
    return int(val, 0)


def generate_inc(length: int, seed: int) -> bytearray:
    start = seed & 0xFF
    base = bytes((start + i) & 0xFF for i in range(256))
    full, rem = divmod(length, 256)
    out = bytearray(base * full)
    if rem:
        out.extend(base[:rem])
    return out


def generate_prbs(length: int, seed: int) -> bytearray:
    lfsr = (seed & 0xFFFFFFFF) if (seed & 0xFFFFFFFF) != 0 else 0x0000ACE1
    out = bytearray(length)
    for i in range(length):
        for _ in range(8):
            lsb = lfsr & 1
            lfsr >>= 1
            if lsb:
                lfsr ^= 0xD0000001
        out[i] = lfsr & 0xFF
    return out


def generate_buffer(pattern: str, length: int, seed: int) -> bytearray:
    if pattern == "inc":
        return generate_inc(length, seed)
    return generate_prbs(length, seed)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate or verify binary DDR4 test files matching kcu105_ddr4_app.exe."
    )
    mode_grp = parser.add_mutually_exclusive_group(required=True)
    mode_grp.add_argument(
        "-g", "--generate", metavar="PATH",
        help="Generate binary test file at PATH"
    )
    mode_grp.add_argument(
        "-v", "--verify", metavar="PATH",
        help="Verify binary readback file at PATH against expected pattern"
    )
    parser.add_argument(
        "-l", "--len", type=parse_int, default=None,
        help="Byte length (required for --generate; defaults to file size for --verify)"
    )
    parser.add_argument(
        "-p", "--pattern", choices=["inc", "prbs"], default="prbs",
        help="Pattern mode: 'inc' or 32-bit LFSR 'prbs' (default: prbs)"
    )
    parser.add_argument(
        "-s", "--seed", type=parse_int, default=0x0000ACE1,
        help="Initial seed/offset (decimal or 0x hex, default: 0x0000ACE1)"
    )
    args = parser.parse_args()

    if args.generate:
        if args.len is None or args.len <= 0 or args.len > 0x80000000:
            print("Error: --len (1 .. 0x80000000) is required with --generate.", file=sys.stderr)
            return 1

        print(f"Generating {args.len} bytes ({args.len / 1e6:.3f} MB) pattern={args.pattern} seed=0x{args.seed:08X}...")
        buf = generate_buffer(args.pattern, args.len, args.seed)
        os.makedirs(os.path.dirname(os.path.abspath(args.generate)), exist_ok=True)
        with open(args.generate, "wb") as f:
            f.write(buf)
        print(f"Wrote '{args.generate}' ({len(buf)} bytes).")
        return 0

    # --verify mode
    if not os.path.isfile(args.verify):
        print(f"Error: File '{args.verify}' not found.", file=sys.stderr)
        return 1

    with open(args.verify, "rb") as f:
        actual = f.read()

    check_len = len(actual) if args.len is None else args.len
    if check_len <= 0 or check_len > len(actual):
        print(f"Error: --len ({check_len}) is invalid for file size {len(actual)}.", file=sys.stderr)
        return 1

    print(f"Verifying {check_len} bytes in '{args.verify}' against pattern={args.pattern} seed=0x{args.seed:08X}...")
    expected = generate_buffer(args.pattern, check_len, args.seed)

    if actual[:check_len] == expected:
        print(f"Verify PASS: all {check_len} bytes matched!")
        return 0

    mismatches = 0
    first_idx = -1
    for i in range(check_len):
        if actual[i] != expected[i]:
            if first_idx < 0:
                first_idx = i
            mismatches += 1

    print(
        f"Verify FAIL: {mismatches} / {check_len} bytes mismatched "
        f"(first mismatch at offset +0x{first_idx:X}: expected 0x{expected[first_idx]:02X}, got 0x{actual[first_idx]:02X})",
        file=sys.stderr
    )
    return 1


if __name__ == "__main__":
    sys.exit(main())
