#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../../.."
grep -Fq 'LiiveRideFeature.mockAppView()' image-lesson-prototype/image_lesson_prototypeApp.swift
grep -Fq 'RideSharingView(service: MockRideSharingService()' Packages/RideSharingFeature/Sources/RideSharingFeature/RideSharingFeature.swift
out="$RUNNER_TEMP/ride-simulator"
result="$RUNNER_TEMP/ride.xcresult"
mkdir -p "$out"

python3 -m pip install --only-binary=:all: --target "$RUNNER_TEMP/ride-python" Pillow==12.3.0
measure() {
    PYTHONPATH="$RUNNER_TEMP/ride-python" python3 scripts/ride-sharing/measure-reference.py "$@"
}

snapshot_result=0
measure "$RUNNER_TEMP/liive-ride-ios-snapshots" swiftui || snapshot_result=$?

device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in reversed(sorted(devices)):
    for device in devices[runtime]:
        if device["name"] in ("iPhone 16 Pro", "iPhone 17", "iPhone 17 Pro"):
            print("Capturing on", device["name"], runtime, file=sys.stderr)
            print(device["udid"])
            sys.exit(0)
sys.exit("No available 402 × 874 iPhone simulator")
')
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
test_result=0
xcodebuild -quiet test -project Packages/RideSharingFeature/ci/RideReference.xcodeproj \
    -scheme RideReference -destination "platform=iOS Simulator,id=$device,arch=$(uname -m)" \
    -parallel-testing-enabled NO -resultBundlePath "$result" ONLY_ACTIVE_ARCH=YES || test_result=$?

if (( test_result != 0 )); then
    echo "Simulator test exited with status $test_result"
    # Keep the XCTest failure visible even when there were no named PNG attachments.
    if xcrun xcresulttool get test-results summary --path "$result" > "$RUNNER_TEMP/ride-summary.json"; then
        python3 - "$RUNNER_TEMP/ride-summary.json" <<'PY'
import json, re, sys
from pathlib import Path

summary = json.loads(Path(sys.argv[1]).read_text())
for failure in summary.get("testFailures", []):
    reason = failure.get("failureText", "").partition("\n")[0]
    reason = re.sub(r"https?://\S+", "[link]", reason)
    print("XCTest failure", failure.get("testName", "unknown"), reason[:400])
PY
    fi
fi

xcrun xcresulttool export attachments --path "$result" --output-path "$RUNNER_TEMP/ride-attachments"
python3 - "$RUNNER_TEMP/ride-attachments" "$out" <<'PY'
from pathlib import Path
import json, re, shutil, sys

source, output = map(Path, sys.argv[1:])
for test in json.loads((source / "manifest.json").read_text()):
    for item in test["attachments"]:
        match = re.fullmatch(r"(0[1-8]-[a-z-]+)(?:_\d+_[0-9A-Fa-f-]+)?\.png", item["suggestedHumanReadableName"])
        if match:
            name = match[1] + ".png"
            shutil.copyfile(source / item["exportedFileName"], output / name)
            print("captured", name)
PY
if (( test_result != 0 )); then exit "$test_result"; fi
measure "$out" ios
exit "$snapshot_result"
