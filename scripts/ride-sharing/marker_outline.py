"""Measure the visible outlines of Liive Ride map markers and captions."""
from itertools import groupby


def car_bounds(image, region, match):
    width, height = image.size
    x0, y0, x1, y1 = region
    pixels = image.load()
    remaining = {
        (x, y)
        for y in range(round(y0 * height / 874), round(y1 * height / 874))
        for x in range(round(x0 * width / 402), round(x1 * width / 402))
        if match(*pixels[x, y][:3])
    }
    # Follow diagonal edges as well as horizontal and vertical edges. The
    # outline can be partly covered by the transfer label in the compact view.
    largest = None
    largest_area = 0
    while remaining:
        start = remaining.pop()
        stack = [start]
        left = right = start[0]
        top = bottom = start[1]
        while stack:
            x, y = stack.pop()
            left, right = min(x, left), max(x, right)
            top, bottom = min(y, top), max(y, bottom)
            for nx in range(x - 1, x + 2):
                for ny in range(y - 1, y + 2):
                    point = (nx, ny)
                    if point in remaining:
                        remaining.remove(point)
                        stack.append(point)
        # A glyph or line of text alone cannot count as a moving marker.
        w = (right + 1 - left) * 402 / width
        h = (bottom + 1 - top) * 874 / height
        if w >= 25 and h >= 25 and w * h > largest_area:
            largest_area = w * h
            largest = (round(left * 402 / width), round(top * 874 / height),
                       round((right + 1) * 402 / width), round((bottom + 1) * 874 / height))
    return largest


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
