#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Capture Liive Ride Android screenshots from a connected emulator/device.

Usage:
  android/scripts/capture-liive-ride-screenshots.sh [--serial SERIAL] [--out DIR] [--skip-build] [--reference-flow]

Environment:
  ADB      adb binary to use. Defaults to adb on PATH.
  GRADLE   gradle binary to use. Defaults to gradle on PATH.

The script installs the debug app by default, clears app state, drives:
destination -> options -> pool matching -> enroute -> complete, and writes PNGs.
--reference-flow requires a disposable emulator with the offline debug build.
It captures all eight reference states including a mock payment and SOS cancellation.
USAGE
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ADB="${ADB:-adb}"
GRADLE="${GRADLE:-gradle}"
PACKAGE="com.liive.ride"
ACTIVITY="com.liive.ride/.MainActivity"
OUT_DIR="${TMPDIR:-/tmp}/liive-ride-screenshots"
SERIAL="${ANDROID_SERIAL:-}"
SKIP_BUILD=0
REFERENCE_FLOW=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --serial)
      SERIAL="$2"
      shift 2
      ;;
    --out)
      OUT_DIR="$2"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    --reference-flow)
      REFERENCE_FLOW=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

pick_serial() {
  if [[ -n "$SERIAL" ]]; then
    echo "$SERIAL"
    return
  fi
  "$ADB" devices | awk '/\tdevice$/ { print $1; exit }'
}

SERIAL="$(pick_serial)"
if [[ -z "$SERIAL" ]]; then
  echo "No connected Android device found. Start an emulator or pass --serial." >&2
  exit 1
fi

adb_device() {
  "$ADB" -s "$SERIAL" "$@"
}

wait_for_boot() {
  adb_device wait-for-device
  for _ in {1..90}; do
    if [[ "$(adb_device shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then
      return
    fi
    sleep 2
  done
  echo "Timed out waiting for Android boot completion on $SERIAL." >&2
  exit 1
}

capture() {
  local name="$1"
  mkdir -p "$OUT_DIR"
  adb_device exec-out screencap -p > "$OUT_DIR/$name.png"
  echo "captured $OUT_DIR/$name.png"
}

dump_ui() {
  local dump="$1"
  local raw="$dump.raw"
  mkdir -p "$(dirname "$dump")"
  if [[ "$REFERENCE_FLOW" == 1 ]]; then
    # exec-out has no controlling terminal. Read the file written by UIAutomator.
    local remote="/data/local/tmp/liive-ride-$-$RANDOM.xml"
    adb_device shell uiautomator dump "$remote" >/dev/null || return 1
    adb_device exec-out cat "$remote" > "$raw" || return 1
  else
    adb_device exec-out uiautomator dump /dev/tty > "$raw" || return 1
  fi
  python3 - "$raw" "$dump" <<'PY'
import sys
from pathlib import Path

raw_path, out_path = map(Path, sys.argv[1:3])
raw = raw_path.read_text(errors="replace")
start = raw.find("<?xml")
end = raw.rfind("</hierarchy>")
if start < 0 or end < 0:
    raise SystemExit(1)
Path(out_path).write_text(raw[start : end + len("</hierarchy>")])
PY
}

find_text_xy() {
  local dump="$1"
  local needle="$2"
  python3 - "$dump" "$needle" "$REFERENCE_FLOW" <<'PY'
import re
import sys
import xml.etree.ElementTree as ET

path, needle = sys.argv[1], sys.argv[2].lower()
root = ET.parse(path).getroot()
for node in root.iter("node"):
    haystacks = [
        node.attrib.get("text", ""),
        node.attrib.get("content-desc", ""),
    ]
    if node.get("package") != "com.liive.ride":
        continue
    if sys.argv[3] == "1":
        matched = any(needle == line.strip().lower() for value in haystacks for line in value.splitlines())
    else:
        matched = any(needle in value.lower() for value in haystacks)
    if matched:
        match = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.attrib.get("bounds", ""))
        if match:
            x1, y1, x2, y2 = map(int, match.groups())
            print(f"{(x1 + x2) // 2} {(y1 + y2) // 2}")
            sys.exit(0)
print("")
PY
}

wait_for_text() {
  local needle="$1"
  local dump="$OUT_DIR/ui.xml"
  local attempt retries=60
  if [[ "$REFERENCE_FLOW" == 1 ]]; then retries=6; fi
  for ((attempt=0; attempt<retries; ++attempt)); do
    if dump_ui "$dump" && [[ -n "$(find_text_xy "$dump" "$needle")" ]]; then
      return 0
    fi
    sleep 1
  done
  if [[ "$REFERENCE_FLOW" == 1 ]]; then
    capture "diagnostic-timeout"
    if [[ -s "$dump" ]]; then
      python3 - "$dump" <<'PY'
import sys
import xml.etree.ElementTree as ET
nodes = list(ET.parse(sys.argv[1]).iter("node"))
print("UI nodes:", len(nodes), "rider nodes:", sum(n.get("package") == "com.liive.ride" for n in nodes))
print("Visible packages:", sorted(set(n.get("package", "") for n in nodes)))
PY
    else
      echo "No readable accessibility hierarchy"
    fi
  fi
  echo "Timed out waiting for text/content-desc containing '$needle'." >&2
  return 1
}

tap_text() {
  local needle="$1"
  local dump="$OUT_DIR/ui.xml"
  if [[ "${2:-}" != "--current" ]]; then wait_for_text "$needle"; fi
  local xy
  xy="$(find_text_xy "$dump" "$needle")"
  if [[ -z "$xy" ]]; then
    echo "Could not find tappable text/content-desc containing '$needle'." >&2
    exit 1
  fi
  local x y
  read -r x y <<< "$xy"
  adb_device shell input tap "$x" "$y"
}

if [[ "$REFERENCE_FLOW" == 1 ]]; then
  if [[ "$SERIAL" != emulator-* || "$(adb_device shell getprop ro.kernel.qemu | tr -d '\r')" != 1 ]]; then
    echo "Reference capture requires an Android emulator." >&2
    exit 1
  fi
fi

wait_for_boot

if [[ "$SKIP_BUILD" -eq 0 ]]; then
  (cd "$ANDROID_DIR" && "$GRADLE" :app:installDebug --no-daemon --console=plain)
fi

if [[ "$REFERENCE_FLOW" == 0 ]]; then
  adb_device shell pm clear "$PACKAGE" >/dev/null
fi
if [[ "$REFERENCE_FLOW" == 1 ]]; then
  adb_device shell am start -W -n "$ACTIVITY"
else
  adb_device shell am start -n "$ACTIVITY" >/dev/null
fi
wait_for_text "Where to?"
capture "01-destination"

if [[ "$REFERENCE_FLOW" == 1 ]]; then
  await_ride() {
    python3 "$SCRIPT_DIR/ride-reference.py" wait "$ADB" "$SERIAL" "$@"
  }

  select_pool() {
    tap_text "Union Square"
    tap_text "Pool"
    wait_for_text 'Confirm Pickup · $9.50'
  }

  select_pool
  capture "02-options-pool"
  tap_text 'Confirm Pickup · $9.50' --current
  await_ride Matching
  sleep 0.6
  capture "03-matching"
  await_ride Enroute 0.32
  capture "04-enroute-compact"
  await_ride Enroute 0.75
  capture "05-enroute-expanded"
  await_ride Complete
  wait_for_text 'Pay $9.50'
  capture "06-payment"
  tap_text 'Pay $9.50' --current
  wait_for_text "Thanks for riding"
  capture "07-receipt"

  tap_text "Done"
  select_pool
  tap_text 'Confirm Pickup · $9.50' --current
  await_ride Matching
  wait_for_text "Emergency SOS"
  await_ride Enroute
  tap_text "Emergency SOS" --current
  wait_for_text "Emergency Alert"
  capture "08-sos-confirmation"
  tap_text "Cancel"
  dump_ui "$OUT_DIR/ui.xml"
  if [[ -n "$(find_text_xy "$OUT_DIR/ui.xml" "Emergency Alert")" ]]; then
    echo "SOS panel was still visible after cancellation." >&2
    exit 1
  fi
  exit 0
fi

tap_text "Union Square"
wait_for_text "Choose your ride"
capture "02-options-premium"

tap_text "Pool"
wait_for_text "2 legs"
capture "03-options-pool"

tap_text "Confirm Pickup"
wait_for_text "Finding your driver"
capture "04-matching"

wait_for_text "On leg 2 of 2"
capture "05-enroute"

wait_for_text "You've arrived"
capture "06-complete"

echo "Liive Ride Android screenshots written to $OUT_DIR"
