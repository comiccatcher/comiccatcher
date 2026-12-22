#!/usr/bin/env python3
"""Make the Android adaptive icon's foreground from assets/icon.png.

Android shows an adaptive icon through a mask (often a circle) that keeps
only the middle 66 of its 108 units, so the full rounded-square icon used as
the foreground was cropped. This lifts the artwork off the icon's teal
(alpha from each pixel's distance to the teal, colour solved so that over
the teal it composites back exactly), and scales it so every artwork pixel
lies inside the safe circle. The background is the teal itself, as a colour
in pubspec.yaml (adaptive_icon_background).

Usage: python3 tool/make_adaptive_icon.py  (prints the teal to use)
"""

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "icon.png"
OUT = ROOT / "assets" / "icon_foreground.png"

CANVAS = 432          # 108 dp at xxxhdpi
SAFE_DIAMETER = 66    # of 108 dp: the part every mask shows
MARGIN = 0.94         # a little inside the safe circle
ART_ALPHA = 0.04      # below this a pixel is background
SOLID_ALPHA = 0.5     # artwork proper; fainter pixels count only as its rim
RIM = 2               # px: how far a faint pixel may lie from solid artwork
BORDER = 6            # px: the square's highlighted rim, never artwork


def main() -> None:
    src = Image.open(SOURCE).convert("RGBA")
    w, h = src.size
    px = src.load()

    # The teal: the commonest opaque colour (the icon's backdrop).
    counts: dict[tuple, int] = {}
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 255:
                counts[(r, g, b)] = counts.get((r, g, b), 0) + 1
    teal = max(counts, key=counts.get)

    # The artwork's lightest colour sets how far "fully art" is from teal.
    def dist(c):
        return math.dist(c[:3], teal)

    far = max(dist(px[x, y]) for y in range(h) for x in range(w) if px[x, y][3] == 255)
    full = far * 0.5  # anything this far from the teal is solid art

    def near_edge(x, y):
        return any(
            not (0 <= x + dx < w and 0 <= y + dy < h) or px[x + dx, y + dy][3] < 255
            for dx in range(-BORDER, BORDER + 1)
            for dy in range(-BORDER, BORDER + 1)
        )

    art = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out = art.load()
    xs, ys = [], []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 255 or near_edge(x, y):
                continue  # outside the rounded square, or its rim
            alpha = min(1.0, dist((r, g, b)) / full)
            if alpha < ART_ALPHA:
                continue
            # Solve c so that alpha*c + (1-alpha)*teal == pixel.
            c = tuple(
                max(0, min(255, round(t + (p - t) / alpha))) for p, t in zip((r, g, b), teal)
            )
            out[x, y] = (*c, round(alpha * 255))
            if alpha >= SOLID_ALPHA:
                xs.append(x)
                ys.append(y)

    # Faint pixels away from the artwork are the backdrop's texture: drop
    # them (the backdrop colour shows there anyway).
    solid = set(zip(xs, ys))
    for y in range(h):
        for x in range(w):
            if out[x, y][3] and (x, y) not in solid:
                near = any(
                    (x + dx, y + dy) in solid for dx in range(-RIM, RIM + 1) for dy in range(-RIM, RIM + 1)
                )
                if not near:
                    out[x, y] = (0, 0, 0, 0)

    # Centre the artwork's bounding box; scale so its farthest pixel from
    # that centre lies inside the safe circle.
    cx, cy = (min(xs) + max(xs) + 1) / 2, (min(ys) + max(ys) + 1) / 2
    reach = max(math.hypot(x + 0.5 - cx, y + 0.5 - cy) for x, y in zip(xs, ys))
    radius = CANVAS * SAFE_DIAMETER / 108 / 2 * MARGIN
    scale = radius / reach
    size = (round(w * scale), round(h * scale))
    scaled = art.resize(size, Image.LANCZOS)
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.alpha_composite(scaled, (round(CANVAS / 2 - cx * scale), round(CANVAS / 2 - cy * scale)))
    canvas.save(OUT)
    print(f"teal #{teal[0]:02x}{teal[1]:02x}{teal[2]:02x}  scale {scale:.2f}  -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
