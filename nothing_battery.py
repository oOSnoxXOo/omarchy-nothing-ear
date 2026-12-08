#!/usr/bin/env python3
"""Read left / right / case battery from Nothing earbuds (e.g. Ear (3), B173).

Talks the Nothing X RFCOMM protocol (read-only battery query 0xC007) and
prints one JSON line for the Omarchy bar widget. No third-party packages.

Usage: nothing_battery.py [--mac AA:BB:..] [--channel 15] [--match "Nothing,Ear"]
"""
import argparse
import json
import re
import socket
import subprocess
import sys
import time

COMPONENTS = {1: "both", 2: "left", 3: "right", 4: "case", 6: "headphones"}


def out(obj):
    print(json.dumps(obj))
    sys.exit(0)


def crc16_modbus(data: bytes) -> int:
    crc = 0xFFFF
    for b in data:
        crc ^= b
        for _ in range(8):
            crc = (crc >> 1) ^ 0xA001 if crc & 1 else crc >> 1
    return crc


def build_request(seq: int) -> bytes:
    # 55 60 01 | cmd 07 C0 (0xC007, LE) | len 00 | 00 | seq | crc16 LE
    body = bytes([0x55, 0x60, 0x01, 0x07, 0xC0, 0x00, 0x00, seq & 0xFF])
    crc = crc16_modbus(body)
    return body + bytes([crc & 0xFF, crc >> 8])


def btctl(*args) -> str:
    try:
        return subprocess.run(["bluetoothctl", *args], capture_output=True,
                              text=True, timeout=5).stdout
    except Exception:
        return ""


def find_device(mac: str, patterns):
    """Return (mac, name) of a connected Nothing device, or (None, None)."""
    listing = btctl("devices", "Connected")
    if not listing.strip():
        # older bluetoothctl: no "Connected" filter
        listing = btctl("devices")
    for line in listing.splitlines():
        m = re.match(r"Device\s+([0-9A-F:]{17})\s+(.*)", line.strip(), re.I)
        if not m:
            continue
        addr, name = m.group(1).upper(), m.group(2).strip()
        if mac and addr != mac.upper():
            continue
        if not mac and not any(p.lower() in name.lower() for p in patterns):
            continue
        info = btctl("info", addr)
        if "Connected: yes" in info:
            return addr, name, info
    return None, None, ""


def bluez_percent(info: str):
    m = re.search(r"Battery Percentage:\s*0x[0-9a-f]+\s*\((\d+)\)", info, re.I)
    return int(m.group(1)) if m else None


def parse_frames(buf: bytes):
    """Yield (cmd, payload) for every complete frame in buf."""
    i = 0
    while i + 10 <= len(buf):
        if buf[i] != 0x55:
            i += 1
            continue
        cmd = buf[i + 3] | (buf[i + 4] << 8)
        length = buf[i + 5]
        end = i + 8 + length + 2
        if end > len(buf):
            break
        yield cmd, buf[i + 8:i + 8 + length]
        i = end


def decode_battery(payload: bytes):
    if not payload:
        return None
    count = payload[0]
    if count == 0 or len(payload) < 1 + count * 2:
        return None
    result = {}
    for k in range(count):
        comp, raw = payload[1 + 2 * k], payload[2 + 2 * k]
        key = COMPONENTS.get(comp)
        if key is None:
            return None
        level = raw & 0x7F
        if level > 100:
            continue  # component not reporting (e.g. case closed far away)
        result[key] = {"level": level, "charging": bool(raw & 0x80)}
    return result or None


def query(mac: str, channel: int, timeout: float = 4.0):
    s = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
    s.settimeout(timeout)
    try:
        s.connect((mac, channel))
        s.sendall(build_request(1))
        buf = b""
        deadline = time.time() + timeout
        while time.time() < deadline:
            try:
                chunk = s.recv(1024)
            except socket.timeout:
                break
            if not chunk:
                break
            buf += chunk
            for cmd, payload in parse_frames(buf):
                if (cmd & 0x0FFF) in (0x007, 0x001):  # battery reply / push
                    bat = decode_battery(payload)
                    if bat:
                        return bat
        return None
    finally:
        s.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mac", default="")
    ap.add_argument("--channel", type=int, default=0)
    ap.add_argument("--match", default="Nothing,Ear (,CMF Buds")
    a = ap.parse_args()

    patterns = [p.strip() for p in a.match.split(",") if p.strip()]
    mac, name, info = find_device(a.mac, patterns)
    if not mac:
        out({"ok": False, "connected": False})

    channels = [a.channel] if a.channel else [15, 16]
    last_err = ""
    for ch in channels:
        try:
            bat = query(mac, ch)
            if bat:
                bat.update({"ok": True, "connected": True, "name": name,
                            "mac": mac, "source": "rfcomm", "channel": ch})
                out(bat)
        except OSError as e:
            last_err = str(e)

    # Fallback: BlueZ only knows one overall value.
    pct = bluez_percent(info)
    out({"ok": pct is not None, "connected": True, "name": name, "mac": mac,
         "source": "bluez", "overall": pct, "error": last_err})


if __name__ == "__main__":
    main()
