"""Full-frame diagnostics for the Liive Ride screenshots. Geometry checks run separately."""
from PIL import Image, ImageChops, ImageFilter, ImageStat


VIEWPORT = (402, 874)
# Rank app content separately from the OS status and home indicator areas.
CONTENT = (0, 56, 402, 840)


def normalized(image):
    return image.convert("RGB").resize(VIEWPORT, Image.Resampling.LANCZOS)


def mean_error(diff):
    return sum(ImageStat.Stat(diff).mean) / 3


def peak_regions(diff):
    # Rank local differences after a small blur. Separate peaks so one long
    # text line or button doesn't crowd out differences elsewhere.
    field = diff.convert("L").filter(ImageFilter.BoxBlur(15))
    scores = field.load()
    peaks = []
    for score, x, y in sorted(
        ((scores[x, y], x, y) for x in range(16, 387, 4) for y in range(72, 825, 4)),
        reverse=True,
    ):
        if not score or len(peaks) == 10:
            break
        if all(abs(x - px) >= 48 or abs(y - py) >= 40 for _, px, py in peaks):
            peaks.append((score, x, y))
    return peaks


def local_offset(reference, native, x, y):
    """Estimate a displacement, in viewport units, without registering or changing either image."""
    left, top, right, bottom = x - 16, y - 16, x + 16, y + 16
    target = reference.crop((left, top, right, bottom))

    def error(dx, dy):
        sample = native.crop((left + dx, top + dy, right + dx, bottom + dy))
        return sum(ImageChops.difference(target, sample).tobytes()) / target.width / target.height

    original = error(0, 0)
    lowest, _, dx, dy = min(
        (error(i, j), i**2 + j**2, i, j)
        for i in range(max(-8, -left), min(8, native.width - right) + 1)
        for j in range(-8, 9)
    )
    gain = round(100 * (original - lowest) / original) if original else 0
    return dx, dy, gain


def fare_gap(name, image):
    """Count clear columns between the currency symbol and digits on the two aqua actions."""
    x, y = {"02": (254, 799), "06": (205, 767)}[name[:2]]
    # The green channel cleanly separates dark glyphs from the aqua fill.
    def ink(column):
        return any(image.getpixel((column, row))[1] < 125 for row in range(y - 10, y + 11))

    left = next((i for i in range(x - 1, x - 15, -1) if ink(i)), None)
    right = next((i for i in range(x, x + 15) if ink(i)), None)
    if left is None or right is None:
        return None
    return right - left - 1


def screen_differences(name, reference, native):
    ref, actual = normalized(reference), normalized(native)
    if name[:2] in ("02", "06"):
        print(f"Fare gap {name} actual={fare_gap(name, actual)} reference={fare_gap(name, ref)}")
    delta = ImageChops.difference(ref, actual)
    channels = delta.split()
    worst = ImageChops.lighter(channels[0], ImageChops.lighter(channels[1], channels[2]))
    large = sum(worst.histogram()[33:])
    print(f"Screen {name} meanRGB={mean_error(delta):.2f}/255 "
          f"appRGB={mean_error(delta.crop(CONTENT)):.2f}/255 "
          f"anyChannelOver32={100 * large / (delta.width * delta.height):.2f}%")
    smooth_ref, smooth_actual = (image.filter(ImageFilter.GaussianBlur(1)) for image in (ref, actual))
    peaks = peak_regions(ImageChops.difference(smooth_ref, smooth_actual))
    gray_ref, gray_actual = smooth_ref.convert("L"), smooth_actual.convert("L")
    for score, x, y in peaks:
        dx, dy, gain = local_offset(gray_ref, gray_actual, x, y)
        print(f"Peak {name[:2]} x={x} y={y} error={score} offset=({dx},{dy}) gain={gain}%")
