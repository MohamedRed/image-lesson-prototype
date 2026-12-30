"""Measure native screenshots against the bezel-cropped Liive Ride reference JPGs."""
from itertools import groupby
from pathlib import Path
import sys

from marker_outline import car_bounds
from screen_differences import screen_differences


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


# Small regions restrict each measurement to one UI element. Coordinates use
# the unframed 402 × 874 viewport. The returned bounds exclude antialiasing.
def aqua(r, g, b):
    return r < 140 and g > 155 and b > 140 and g - r > 70


def coral(r, g, b):
    return r > 210 and g < 143 and b < 160


def white(r, g, b):
    return min(r, g, b) > 160


def muted_fill(r, g, b):
    return 22 <= r <= 50 and 45 <= g <= 70 and 52 <= b <= 82


def secondary_text(r, g, b):
    return 85 < r < 176 and abs(b - r) < 40


def mint(r, g, b):
    return r < 120 and g > 145 and b < 170 and g - b > 36


def amber(r, g, b):
    return r > 184 and g > 130 and b < 132 and r - b > 90


def danger_text(r, g, b):
    return r > 125 and r - g > 55 and r - b > 48


# A white seam across a pin's neck moves the first white row above its tip.
destination_tip = ("destination-tip", (249, 158, 251, 172), white)
transfer_tip = ("transfer-tip", (149, 341, 151, 355), white)
active_map = [
    destination_tip, transfer_tip,
    ("SOS", (320, 100, 399, 185), coral),
    ("sos-title", (335, 121, 383, 146), white),
    ("sos-help", (335, 146, 383, 166), white),
]
enroute = [
    *active_map,
    ("avatar", (10, 487, 98, 592), aqua),
    ("driver-first-name", (91, 502, 153, 533), white),
    ("driver-last-name", (91, 533, 153, 558), white),
    ("stars", (100, 492, 242, 590), amber),
    ("driver-rating", (223, 514, 255, 549), white),
    ("call-driver", (330, 520, 375, 571), aqua),
    ("away", (268, 546, 324, 575), secondary_text),
    ("ETA", (235, 493, 323, 577), aqua),
    ("journey-title", (48, 610, 280, 646), white),
    ("transfer-status", (48, 716, 380, 756), secondary_text),
    ("cancel-ride", (206, 749, 390, 844), danger_text),
]
controls = {
    "01": [
        ("where-to", (10, 450, 225, 501), white),
        ("union-square", (70, 692, 335, 752), white),
        ("address", (75, 728, 284, 755), secondary_text),
    ],
    "02": [
        destination_tip,
        ("options-title", (50, 222, 300, 263), white),
        ("pool", (5, 283, 397, 371), aqua),
        ("pool-detail", (75, 333, 300, 363), secondary_text),
        ("premium-detail", (75, 411, 300, 443), secondary_text),
        ("exclusive-detail", (75, 491, 300, 521), secondary_text),
        ("pool-subtitle", (73, 674, 310, 714), secondary_text),
        ("confirm", (0, 758, 402, 846), aqua),
    ],
    "03": [
        *active_map,
        ("pickup-dot", (180, 499, 212, 525), white),
        ("matching-title", (45, 616, 357, 668), white),
        ("matching-description", (40, 665, 362, 713), secondary_text),
    ],
    "04": enroute + [("car", (109, 350, 194, 434), white)],
    "05": enroute + [("car", (160, 204, 260, 303), white)],
    "06": [
        ("arrived", (0, 352, 60, 413), mint),
        ("fare-label", (19, 424, 160, 462), secondary_text),
        ("tax-label", (19, 464, 160, 497), secondary_text),
        ("total", (260, 537, 380, 579), white),
        ("rate", (115, 649, 284, 691), secondary_text),
        ("rating-stars", (101, 688, 300, 730), muted_fill),
        ("pay", (0, 720, 402, 814), aqua),
    ],
    "07": [
        ("flag", (140, 590, 260, 685), mint),
        ("receipt-title", (38, 681, 364, 727), white),
        ("receipt-detail", (42, 719, 360, 761), secondary_text),
        ("done", (0, 758, 402, 846), aqua),
    ],
    "08": [
        ("alert-title", (68, 313, 334, 367), white),
        ("alert-message", (68, 360, 334, 434), secondary_text),
        ("emergency", (48, 421, 354, 506), coral),
        ("cancel", (112, 504, 290, 555), aqua),
    ],
}


def bounds(image, region, match):
    width, height = image.size
    pixels = image.load()
    x0, y0, x1, y1 = region
    left, top, right, bottom = width, height, 0, 0
    for y in range(round(y0 * height / 874), round(y1 * height / 874)):
        for x in range(round(x0 * width / 402), round(x1 * width / 402)):
            if match(*pixels[x, y][:3]):
                left, top = min(left, x), min(top, y)
                right, bottom = max(right, x + 1), max(bottom, y + 1)
    if not right:
        return None
    return (round(left * 402 / width), round(top * 874 / height),
            round(right * 402 / width), round(bottom * 874 / height))


def report_controls(name, reference, actual, issues, platform=None):
    for label, region, match in controls[name[:2]]:
        locate = car_bounds if label == "car" else bounds
        expected = locate(reference, region, match)
        observed = locate(actual, region, match)
        print(f"Bounds {name} {label} actual={observed} reference={expected}")
        # Interactive captures can land between ticks of the moving car.
        moving = label == "car" and platform == "ios"
        if not expected:
            raise ValueError(f"{name}: reference region for {label} is empty")
        if moving and not observed:
            issues.append(f"{name}: moving car missing")
        if platform != "android" and not moving:
            if not observed or any(abs(a - b) > 4 for a, b in zip(observed, expected)):
                issues.append(f"{name}: {label} missing or displaced by more than 4 units")
            elif label == "receipt-detail" and abs((observed[2] - observed[0]) - (expected[2] - expected[0])) > 4:
                issues.append(f"{name}: receipt caption width differs by more than 4 units")
        # A wrap beneath the driver's name shifts the rating left by about 55 points.
        if platform == "android" and label == "stars" and (not observed or abs(observed[0] - expected[0]) > 8):
            issues.append(f"{name}: rating missing or no longer beside driver name")


def grabber(image, top):
    # Measure the 36 × 5 handle separately from the sheet's low-contrast edge.
    rect = bounds(image, (177, top + 1, 225, top + 18), muted_fill)
    if not rect or abs(rect[2] - rect[0] - 36) > 3:
        raise ValueError(f"Missing or malformed handle near {top}: {rect}")
    return rect


def measure(directory, platform):
    from PIL import Image

    scale, unit = {
        "android": (2, "dp"), "compose": (2, "dp"), "ios": (3, "pt"), "swiftui": (2, "pt")
    }[platform]
    suffix = "-dark.png" if platform == "swiftui" else ".png"
    issues = []
    print(f"Comparing {platform} to the eight TIDE references")
    refs = Path(__file__).resolve().parents[2] / "Liive Ride Design System/references/claude-flow"
    if platform in ("ios", "compose"):
        from compare_captures import write_report

        write_report(directory, platform, refs, FRAMES)
    for name, (left, top) in FRAMES.items():
        with Image.open(refs / f"{name}.jpg") as source, Image.open(directory / f"{name}{suffix}") as actual:
            if actual.size != (402 * scale, 874 * scale):
                raise ValueError(f"{name}: expected 402 × 874 {unit} at {scale}x, got {actual.size}")
            reference = source.crop((left, top, left + 447, top + 972))
            screen_differences(name, reference, actual)
            dialog = name.startswith("08")
            target = panel_top(reference, dialog)
            result = panel_top(actual, dialog, platform)
            if not dialog and platform != "android":
                handle = grabber(reference, target)
                actual_handle = grabber(actual, result)
                # The reference kit places the handle 8 units below the top edge.
                # JPEG ringing can move a background-only sample by several rows.
                target = handle[1] - 8
                print(f"Bounds {name} grabber actual={actual_handle} reference={handle}")
                if any(abs(a - b) > 4 for a, b in zip(actual_handle, handle)):
                    issues.append(f"{name}: sheet handle displaced by more than 4{unit}")
            print(f"Geometry {name} top={result}{unit} reference={target}{unit} delta={result - target}{unit}")
            report_controls(name, reference, actual, issues, platform)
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
