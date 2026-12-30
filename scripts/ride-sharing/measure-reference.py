"""Measure native screenshots against the bezel-cropped Liive Ride reference JPGs."""
from itertools import groupby
from pathlib import Path
import sys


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


def panel_top(image, dialog, platform=None):
    width, height = image.size
    pixels = image.load()
    # Sample the side gutter, away from the nav bar and the controls.
    sample = (width // 5, height // 2) if dialog else (width // 50, height * 9 // 10)
    if not dialog and platform in ("swiftui", "ios", "compose"):
        # Same inset as the Swift snapshot reader, away from the curved corners.
        sample = (width // 4, height * 97 // 100)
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


def pin_center(image, kind):
    """Measure the colored disk, excluding the label, route, pointer and SOS."""
    width, height = image.size
    pixels = image.load()
    if kind == "destination":
        area = (214, 116, 286, 171)
    else:
        area = (112, 297, 188, 353)
    left, top, right, bottom = area
    rows = []
    for y in range(round(top * height / 874), round(bottom * height / 874)):
        xs = []
        for x in range(round(left * width / 402), round(right * width / 402)):
            r, g, b = pixels[x, y][:3]
            if kind == "destination":
                match = r > 190 and g < 143 and b < 160
            else:
                match = r > 200 and 140 < g < 225 and b < 135
            if match:
                xs.append(x)
        if xs and (xs[-1] - xs[0]) * 402 / width > 12:
            rows.append(((xs[0] + xs[-1] + 1) * 201 / width, (y + 0.5) * 874 / height))
    if len(rows) < height * 12 / 874:
        raise ValueError(f"No {kind} pin found")
    return tuple(round(sum(axis) / len(rows)) for axis in zip(*rows))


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


def measure(directory, platform):
    from PIL import Image

    scale, unit = {
        "android": (2, "dp"), "compose": (2, "dp"), "ios": (3, "pt"), "swiftui": (2, "pt")
    }[platform]
    suffix = "-dark.png" if platform == "swiftui" else ".png"
    issues = []
    print(f"Comparing {platform} to the eight TIDE references")
    refs = Path(__file__).resolve().parents[2] / "Liive Ride Design System/references/claude-flow"
    for name, (left, top) in FRAMES.items():
        with Image.open(refs / f"{name}.jpg") as source, Image.open(directory / f"{name}{suffix}") as actual:
            if actual.size != (402 * scale, 874 * scale):
                raise ValueError(f"{name}: expected 402 × 874 {unit} at {scale}x, got {actual.size}")
            reference = source.crop((left, top, left + 447, top + 972))
            dialog = name.startswith("08")
            target = panel_top(reference, dialog)
            result = panel_top(actual, dialog, platform)
            print(f"Geometry {name} top={result}{unit} reference={target}{unit} delta={result - target}{unit}")
            # The live Android system navigation inset varies with the emulator profile.
            if platform != "android" and abs(result - target) > 4:
                issues.append(f"{name}: sheet or dialog displaced by more than 4{unit}")
            if name.startswith(("03", "04", "05")):
                accent = destination_accent(actual)
                expected = destination_accent(reference)
                print(f"Destination accent {name} width={accent}{unit} reference={expected}{unit}")
                if abs(accent - expected) > 4:
                    issues.append(f"{name}: destination accent width differs by more than 4{unit}")
                for kind in ("destination", "transfer"):
                    center = pin_center(actual, kind)
                    goal = pin_center(reference, kind)
                    print(f"Pin {name} {kind} center={center} reference={goal} {unit}")
                    if any(abs(a - b) > 4 for a, b in zip(center, goal)):
                        issues.append(f"{name}: {kind} pin displaced by more than 4{unit}")
    if issues:
        raise ValueError("\n".join(issues))


if __name__ == "__main__":
    measure(Path(sys.argv[1]), sys.argv[2])
