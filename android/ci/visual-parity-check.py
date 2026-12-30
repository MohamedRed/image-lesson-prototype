#!/usr/bin/env python3
"""Static guardrails for Liive Ride Android visual parity.

These checks cover small, high-impact typography/spacing decisions that are easy
for CI to verify and that protect the Appetize/Claude parity evidence.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DESIGN_SYSTEM = ROOT / "app/src/main/java/com/liive/ride/designsystem"

source = (DESIGN_SYSTEM / "LiiveDriverCard.kt").read_text()

required_snippets = {
    "driver name should use titleMedium so `John Driver` does not truncate in the Pixel/Appetize card":
        "style = MaterialTheme.typography.titleMedium,",
    "allow the name to wrap beside the rating in the enroute card":
        "maxLines = 2,",
    "driver card row spacing should be compact enough for Pixel/Appetize width":
        "val RowSpacing = LiiveSpacing.s + LiiveSpacing.xs2",
    "driver avatar should keep a compact but touch-safe 52dp footprint":
        "val AvatarSize = LiiveControl.lg + LiiveSpacing.xs2",
}

missing = [message for message, snippet in required_snippets.items() if snippet not in source]

typography = (DESIGN_SYSTEM / "Type.kt").read_text()
if "FontVariation.weight(weight.weight)" not in typography:
    missing.append("map each Schibsted font weight to its variable font axis")

marker = (DESIGN_SYSTEM / "LiiveMapMarker.kt").read_text()
label = marker.partition("fun MarkerLabel(")[2].partition("\n}")[0]
if ".fillMaxWidth(" in label or ".fillMaxSize(" in label:
    missing.append("map marker labels must wrap padded text instead of expanding to the width cap")
if ".drawBehind" not in label or "size.width" not in label:
    missing.append("draw the marker accent at the measured label width without a layout child")
if not all((
    ".widthIn(max = LiiveMapMarkerLayout.MaxLabelWidth)" in marker,
    "maxLines = 1" in label,
    "TextOverflow.Ellipsis" in label,
)):
    missing.append("keep long marker labels bounded to one line")

if missing:
    for message in missing:
        print(f"visual parity check failed: {message}")
    raise SystemExit(1)

print("visual-parity-checks-passed")
