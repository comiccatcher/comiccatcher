#!/usr/bin/env python3
"""Make the Android adaptive icon's foreground from assets/icon_master.png.

Android shows an adaptive icon through a mask (often a circle) that keeps
only the middle 66 of its 108 units, so the full rounded-square icon used as
the foreground was cropped. This lifts the artwork off the icon's teal
(alpha from each pixel's distance to the teal, colour solved so that over
the teal it composites back exactly), and scales it so every artwork pixel
lies inside the safe circle. The background is the teal itself, as a colour
in pubspec.yaml (adaptive_icon_background).

The master is the Python app's 1024 px icon (resources/app.png).

Usage: python3 tool/make_adaptive_icon.py  (prints the teal to use)
"""

import math
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "icon_master.png"
OUT = ROOT / "assets" / "icon_foreground.png"

CANVAS = 1024         # the foreground's size (the tool scales it per density)
SAFE_DIAMETER = 66    # of 108 dp: the part every mask shows
MARGIN = 0.94         # a little inside the safe circle
ART_ALPHA = 0.04      # below this a pixel is background
SOLID_ALPHA = 0.5     # artwork proper; fainter pixels count only as its rim

# Distances in pixels of a 256 px icon, scaled to the master's size.
RIM_256 = 2           # how far a faint pixel may lie from solid artwork
BORDER_256 = 6        # the square's highlighted rim, never artwork


def odd(n: float) -> int:
    """A filter size: odd, at least 3."""
    n = max(3, round(n))
    return n if n % 2 else n + 1


def lift_artwork(src: Image.Image):
    """The icon's artwork alone, off its teal backdrop.

    Returns (teal, art, solid): the backdrop colour; the artwork as RGBA
    (alpha from each pixel's distance to the teal, colour solved so that
    over the teal it composites back exactly); and the solid artwork's
    pixel coordinates (xs, ys).
    """
    w, h = src.size
    unit = w / 256
    px = src.load()

    # The teal: the commonest opaque colour (the icon's backdrop).
    counts = src.getcolors(w * h)
    teal = max((c for c in counts if c[1][3] == 255), key=lambda c: c[0])[1][:3]

    # Inside the square, clear of its rim: the opaque area, eroded.
    opaque = src.getchannel("A").point(lambda a: 255 if a == 255 else 0)
    inner = opaque.filter(ImageFilter.MinFilter(odd(2 * BORDER_256 * unit + 1))).load()

    def dist(c):
        return math.dist(c[:3], teal)

    far = max(dist(px[x, y]) for y in range(0, h, 2) for x in range(0, w, 2) if inner[x, y])
    full = far * 0.5  # anything this far from the teal is solid art

    art = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out = art.load()
    solid = Image.new("L", (w, h), 0)
    solid_px = solid.load()
    for y in range(h):
        for x in range(w):
            if not inner[x, y]:
                continue
            r, g, b, _ = px[x, y]
            alpha = min(1.0, dist((r, g, b)) / full)
            if alpha < ART_ALPHA:
                continue
            # Solve c so that alpha*c + (1-alpha)*teal == pixel.
            c = tuple(max(0, min(255, round(t + (p - t) / alpha))) for p, t in zip((r, g, b), teal))
            out[x, y] = (*c, round(alpha * 255))
            if alpha >= SOLID_ALPHA:
                solid_px[x, y] = 255

    # Faint pixels away from the artwork are the backdrop's texture: drop
    # them (the backdrop colour shows there anyway).
    near = solid.filter(ImageFilter.MaxFilter(odd(2 * RIM_256 * unit + 1))).load()
    xs, ys = [], []
    for y in range(h):
        for x in range(w):
            if out[x, y][3]:
                if not near[x, y]:
                    out[x, y] = (0, 0, 0, 0)
                elif solid_px[x, y]:
                    xs.append(x)
                    ys.append(y)
    return teal, art, (xs, ys)


def main() -> None:
    src = Image.open(SOURCE).convert("RGBA")
    w, h = src.size
    teal, art, (xs, ys) = lift_artwork(src)

    # Centre the artwork's bounding box; scale so its farthest pixel from
    # that centre lies inside the safe circle.
    cx, cy = (min(xs) + max(xs) + 1) / 2, (min(ys) + max(ys) + 1) / 2
    reach = max(math.hypot(x + 0.5 - cx, y + 0.5 - cy) for x, y in zip(xs, ys))
    radius = CANVAS * SAFE_DIAMETER / 108 / 2 * MARGIN
    scale = radius / reach
    scaled = art.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    canvas.alpha_composite(scaled, (round(CANVAS / 2 - cx * scale), round(CANVAS / 2 - cy * scale)))
    canvas.save(OUT)
    print(f"teal #{teal[0]:02x}{teal[1]:02x}{teal[2]:02x}  scale {scale:.2f}  -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
