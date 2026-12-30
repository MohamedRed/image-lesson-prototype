"""Synchronize emulator screenshots with the persisted offline ride and measure them."""
import json
from itertools import groupby
from pathlib import Path
import subprocess
import sys
import time
import xml.etree.ElementTree as ET


def await_ride(adb, serial, phase, progress="0"):
    deadline = time.monotonic() + 40
    while time.monotonic() < deadline:
        result = subprocess.run(
            [adb, "-s", serial, "exec-out", "run-as", "com.liive.ride", "cat",
             "shared_prefs/liive_ride_state.xml"],
            capture_output=True, timeout=5, check=True,
        )
        raw = ET.fromstring(result.stdout).findtext("string[@name='ride_ui_state']")
        state = json.loads(raw)
        if state["phase"] == phase and state["activeSessionId"]:
            if (state["activeSessionId"] != "ride_mock_001" or state["tier"] != "Pool"
                    or state["destinationId"] != "union-square" or state["paid"]):
                raise SystemExit("Expected the unpaid offline Union Square Pool fixture.")
            actual = state["carProgress"]
            if actual >= float(progress):
                if phase == "Enroute" and actual > float(progress) + 0.1:
                    raise SystemExit(f"Missed enroute capture at {progress}, observed {actual}")
                print(f"Confirmed offline Pool {phase} progress={actual:.3f}")
                return
        time.sleep(0.08)
    raise SystemExit(f"Timed out waiting for {phase} progress={progress}")


# Reference frames exclude the outer device bezel. The original JPGs have
# different canvas offsets but the same 402 × 874 design viewport.
FRAMES = {
    "01-destination": (43, 25),
    "02-options-pool": (37, 23),
    "03-matching": (57, 27),
    "04-enroute-compact": (37, 35),
    "05-enroute-expanded": (55, 39),
    "06-payment": (55, 37),
    "07-receipt": (47, 41),
    "08-sos-confirmation": (45, 35),
}


def panel_top(image, dialog):
    width, height = image.size
    pixels = image.load()
    # Sample the side gutter, away from the nav bar and the controls.
    sample = (width // 5, height // 2) if dialog else (width // 50, height * 9 // 10)
    target = pixels[sample][:3]
    columns = range(0, width, max(1, width // 100))
    consecutive = 0
    required = round(4 * height / 874)
    for y in range(height):
        hits = 0
        for x in columns:
            rgb = pixels[x, y]
            if all(abs(rgb[i] - target[i]) <= 3 for i in range(3)):
                hits += 1
        consecutive = consecutive + 1 if hits > len(columns) * 0.57 else 0
        if consecutive == required:
            top = round((y + 1 - required) * 874 / height)
            if top > 0:
                return top
            break
    raise ValueError("No distinct sheet or SOS panel found")


def destination_accent(image):
    """Width of the coral rule under Union Square, excluding the pin and SOS."""
    width, height = image.size
    pixels = image.load()
    longest = 0
    for y in range(round(height * 0.20), round(height * 0.26)):
        row = []
        for x in range(round(width * 0.39), round(width * 0.83)):
            r, g, b = pixels[x, y][:3]
            row.append(r > 120 and r > 1.45 * g and r > 1.4 * b)
        for coral, group in groupby(row):
            if coral:
                longest = max(longest, sum(group))
    return round(longest * 402 / width)


def measure(directory):
    from PIL import Image

    refs = Path(__file__).resolve().parents[2] / "Liive Ride Design System/references/claude-flow"
    for name, (left, top) in FRAMES.items():
        with Image.open(refs / f"{name}.jpg") as source, Image.open(directory / f"{name}.png") as actual:
            if actual.size != (804, 1748):
                raise ValueError(f"{name}: expected 402 × 874 dp at 2x, got {actual.size}")
            reference = source.crop((left, top, left + 447, top + 972))
            dialog = name.startswith("08")
            target = panel_top(reference, dialog)
            result = panel_top(actual, dialog)
            print(f"Geometry {name} top={result}dp reference={target}dp delta={result - target}dp")
            if name.startswith(("03", "04", "05")):
                accent = destination_accent(actual)
                expected = destination_accent(reference)
                print(f"Destination accent {name} width={accent}dp reference={expected}dp")
                if not expected / 2 < accent < expected * 1.5:
                    raise ValueError(f"{name}: missing or oversized destination label")


if __name__ == "__main__":
    if sys.argv[1] == "wait":
        await_ride(*sys.argv[2:])
    elif sys.argv[1] == "measure":
        measure(Path(sys.argv[2]))
    else:
        raise SystemExit("Expected wait or measure")
