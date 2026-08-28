#!/usr/bin/env python3
"""Local evdev keyboard counter for the Quickshell keyboard heatmap."""

import errno
import fcntl
import glob
import json
import os
import select
import struct
import sys
import time

EVENT_SIZE = 24  # Linux input_event on 64-bit systems
STATE_DIR = os.path.join(
    os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")),
    "quickshell", "user"
)
STATE_FILE = os.path.join(STATE_DIR, "keyboard_counts.json")
LOCK_FILE = "/tmp/quickshell-keyboard-stats.lock"


def open_keyboard(path):
    """Open only devices exposing normal keyboard key capabilities."""
    event = os.path.basename(path)
    try:
        with open(f"/sys/class/input/{event}/device/name", encoding="utf-8") as stream:
            name = stream.read().strip().lower()
        fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        # EVIOCGBIT(EV_KEY, ...) — query the kernel capability bitmap.
        size = 256
        request = (2 << 30) | (ord("E") << 8) | (0x20 + 1) | (size << 16)
        bitmap = bytearray(size)
        fcntl.ioctl(fd, request, bitmap, True)
        # A normal keyboard exposes A (30), Z (44), and Enter (28).
        keyboard = all(bitmap[code // 8] & (1 << (code % 8)) for code in (28, 30, 44))
        if keyboard or "ydotool" in name:
            return fd
        os.close(fd)
        return None
    except OSError:
        return None


def current_boot_id():
    try:
        with open("/proc/sys/kernel/random/boot_id", encoding="utf-8") as stream:
            return stream.read().strip()
    except OSError:
        return ""


def write_state(counts, boot_id):
    os.makedirs(STATE_DIR, mode=0o700, exist_ok=True)
    payload = {
        "total": sum(counts.values()),
        "keys": counts,
        "updated": int(time.time()),
        "boot_id": boot_id,
    }
    temporary = f"{STATE_FILE}.tmp"
    with open(temporary, "w", encoding="utf-8") as stream:
        json.dump(payload, stream, ensure_ascii=False, separators=(",", ":"))
        stream.flush()
        os.fsync(stream.fileno())
    os.replace(temporary, STATE_FILE)


def load_state(boot_id):
    try:
        with open(STATE_FILE, encoding="utf-8") as stream:
            payload = json.load(stream)
            stored_boot_id = payload.get("boot_id", "")
            if boot_id and stored_boot_id and stored_boot_id != boot_id:
                return {}
            return {k: int(v) for k, v in payload.get("keys", {}).items()}
    except (OSError, ValueError, TypeError):
        return {}


def main():
    lock = open(LOCK_FILE, "w", encoding="utf-8")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0  # A previous Quickshell instance is already collecting.

    boot_id = current_boot_id()
    counts = load_state(boot_id)
    devices = {}
    last_scan = 0
    last_write = 0
    try:
        while True:
            if time.monotonic() - last_scan > 3 or not devices:
                for path in glob.glob("/dev/input/event*"):
                    if path in devices:
                        continue
                    fd = open_keyboard(path)
                    if fd is not None:
                        devices[path] = fd
                        print(f"keyboard_stats: listening to {path}", file=sys.stderr)
                last_scan = time.monotonic()

            if not devices:
                time.sleep(1)
                continue

            ready, _, _ = select.select(list(devices.values()), [], [], 1)
            for fd in ready:
                try:
                    data = os.read(fd, EVENT_SIZE * 8)
                except OSError as error:
                    if error.errno not in (errno.EAGAIN, errno.EWOULDBLOCK):
                        for path, value in list(devices.items()):
                            if value == fd:
                                devices.pop(path, None)
                                os.close(fd)
                    continue

                for offset in range(0, len(data) - EVENT_SIZE + 1, EVENT_SIZE):
                    _, _, event_type, code, value = struct.unpack_from("llHHi", data, offset)
                    # EV_KEY=1, value=1 is key down; value=2 is auto-repeat.
                    if event_type == 1 and value == 1 and code < 256:
                        key = KEY_NAMES.get(code, f"KEY_{code}")
                        counts[key] = counts.get(key, 0) + 1

            if time.monotonic() - last_write > 1:
                write_state(counts, boot_id)
                last_write = time.monotonic()
    finally:
        write_state(counts, boot_id)
        for fd in devices.values():
            os.close(fd)


KEY_NAMES = {
    1: "ESC", 2: "1", 3: "2", 4: "3", 5: "4", 6: "5", 7: "6", 8: "7", 9: "8", 10: "9", 11: "0",
    12: "-", 13: "=", 14: "BACKSPACE", 15: "TAB", 16: "Q", 17: "W", 18: "E", 19: "R", 20: "T",
    21: "Y", 22: "U", 23: "I", 24: "O", 25: "P", 26: "[", 27: "]", 28: "ENTER", 29: "CTRL",
    30: "A", 31: "S", 32: "D", 33: "F", 34: "G", 35: "H", 36: "J", 37: "K", 38: "L", 39: ";",
    40: "'", 41: "`", 42: "SHIFT", 43: "\\", 44: "Z", 45: "X", 46: "C", 47: "V", 48: "B",
    49: "N", 50: "M", 51: ",", 52: ".", 53: "/", 54: "SHIFT", 55: "NUM*", 56: "ALT", 57: "SPACE",
    58: "CAPS", 59: "F1", 60: "F2", 61: "F3", 62: "F4", 63: "F5", 64: "F6", 65: "F7", 66: "F8",
    67: "F9", 68: "F10", 87: "F11", 88: "F12", 97: "CTRL", 100: "ALT", 102: "HOME", 103: "UP",
    104: "PAGEUP", 105: "LEFT", 106: "RIGHT", 107: "END", 108: "DOWN", 109: "PAGEDOWN", 110: "INSERT",
    111: "DELETE", 125: "META", 126: "META", 79: "NUM1", 80: "NUM2", 81: "NUM3", 82: "NUM0",
    83: "NUM.", 84: "NUM5", 85: "NUM6", 86: "NUM+", 87: "F11", 98: "NUM/", 71: "NUM7", 72: "NUM8", 73: "NUM9",
}


if __name__ == "__main__":
    sys.exit(main())
