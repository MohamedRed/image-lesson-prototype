"""Synchronize emulator screenshots with the persisted offline ride."""
import json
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


if __name__ == "__main__":
    if sys.argv[1] != "wait":
        raise SystemExit("Expected wait")
    await_ride(*sys.argv[2:])
