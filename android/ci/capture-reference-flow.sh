#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$RUNNER_TEMP/ride-avd"
mkdir -p "$ANDROID_AVD_HOME"
serial=emulator-5554
out="$RUNNER_TEMP/ride-flow"
image='system-images;android-33;default;x86_64'

grep -Fq 'bindRideService(service: MockRideService)' android/app/src/main/java/com/liive/ride/di/RideModule.kt
python3 -m pip install --only-binary=:all: --target "$RUNNER_TEMP/ride-python" Pillow==12.2.0
sdkmanager "platform-tools" "emulator" "$image"
echo no | avdmanager create avd --name liive_ride --package "$image"
# Use the emulator's explicit software CPU mode without changing runner permissions.
ANDROID_I_WANT_MY_TCG=yes emulator @liive_ride -port 5554 -no-window -no-audio -no-snapshot -no-boot-anim \
  -accel off -gpu software -camera-back none -camera-front none > "$RUNNER_TEMP/ride-emulator.log" 2>&1 &
emulator_pid=$!
trap 'kill "$emulator_pid" 2>/dev/null || true' EXIT

for attempt in {1..300}; do
  if ! kill -0 "$emulator_pid" 2>/dev/null; then
    grep -Ei 'error|fatal|acceleration' "$RUNNER_TEMP/ride-emulator.log" | tail -10 >&2
    exit 1
  fi
  if [[ "$(adb -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)" == 1 ]]; then
    break
  fi
  if (( attempt % 30 == 0 )); then
    echo "Waiting for software Android boot ($(( attempt * 2 ))s)"
  fi
  sleep 2
done
[[ "$(adb -s "$serial" shell getprop sys.boot_completed | tr -d '\r')" == 1 ]]
adb -s "$serial" shell wm size 804x1748
adb -s "$serial" shell wm density 320
adb -s "$serial" shell input keyevent KEYCODE_WAKEUP
adb -s "$serial" shell wm dismiss-keyguard
adb -s "$serial" install "$RUNNER_TEMP/ride-apk/app-debug.apk"
if ! android/scripts/capture-liive-ride-screenshots.sh --serial "$serial" --skip-build --reference-flow --out "$out"; then
  if [[ -s "$out/diagnostic-timeout.png" ]]; then
    PYTHONPATH="$RUNNER_TEMP/ride-python" python3 - "$out/diagnostic-timeout.png" <<'PY'
from PIL import Image
import sys
image = Image.open(sys.argv[1])
print("Timeout frame dimensions:", image.size)
PY
  fi
  exit 1
fi
PYTHONPATH="$RUNNER_TEMP/ride-python" python3 scripts/ride-sharing/measure-reference.py "$out" android
