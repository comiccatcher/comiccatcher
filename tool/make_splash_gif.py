#!/usr/bin/env python3
"""Make the splash animation: the comic reeled up out of the water.

The rod waits over moving water, its line running down under the surface;
the comic breaks the surface with a splash, rises dripping on the line,
swings on the hook and settles as the water slides away, ending as the
icon's artwork on its teal (full bleed, without the icon's rounded square). Made from the icon's own artwork (assets/icon_master.png,
lifted off its teal by make_adaptive_icon.lift_artwork), drawn at the
master's size and saved smaller.

Usage: python3 tool/make_splash_gif.py [out.gif]   (default build/splash.gif)
"""

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_adaptive_icon import SOURCE, lift_artwork  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT / "build" / "splash.gif"

OUT_SIZE = 512
# A frame's time: a GIF counts in hundredths of a second. 20 ms (was 50):
# the same frames, played quicker. Flutter changes a GIF's frame only on
# a redraw, once its time has passed: 20 ms shows each for two redraws on
# a 60 Hz screen (33 ms); 30 ms often slipped to three (50 ms).
FRAME_MS = 20
HOLD_MS = 200           # the last frame (the artwork at rest) stays this long
# (lib/ui/splash_screen.dart: kSplashFrames and kSplashHold match these)

# Where things are in the 1024 px master.
LINE_X = 748            # the line hangs straight down here
LINE_TOP = 205          # it leaves the rod's tip here
LINE_HALF_WIDTH = 4
HOOK_EYE_Y = 405        # the hook's eye: where the line meets it
COMIC_REGION = (560, 400)  # the hook and comic: right of x, below y
LINE_STRIP = (736, 760)    # the line's columns, between the tip and the eye
ROD_BUTT = (130, 860)   # the rod tilts about its butt

# The story, in frames.
WAIT_END = 10           # the line in the water
PULL_END = 32           # the comic reeled up into place
SWING_END = 52          # swinging on the hook, the water leaving
BLEND_FRAMES = 5        # the last frames blend into the artwork as drawn
TOTAL = 60

START_DEPTH = 560       # the comic starts this far below its place
SURFACE_Y = 860         # the water's surface (clear of the comic's bottom)
WATER_GONE_Y = 1090
ROD_PULL_TILT = -3.0    # degrees: the rod bends under the catch
SWING_DEGREES = 11.0
SWING_PERIOD = 14       # frames
SWING_DECAY = 8         # frames

WAVE_AMPLITUDE = 14
WAVE_LENGTH = 260
WAVE_SPEED = 0.35       # radians a frame
CREST_WIDTH = 7
DROPS = 16
GRAVITY = 3.2           # px a frame squared


def ease_out_cubic(t: float) -> float:
    return 1 - (1 - t) ** 3


def ease_in_out(t: float) -> float:
    return t * t * (3 - 2 * t)


def progress(frame: int, start: int, end: int) -> float:
    return min(1.0, max(0.0, (frame - start) / (end - start)))


def shade(c, f):
    return tuple(max(0, min(255, round(v * f))) for v in c)


def main() -> None:
    out_path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_OUT
    master = Image.open(SOURCE).convert("RGBA")
    size = master.size[0]
    teal, art, _ = lift_artwork(master)
    cream = max(art.getcolors(size * size), key=lambda c: c[0] if c[1][3] == 255 else 0)[1][:3]

    # Layers: the hook and comic; the rod (without the line, redrawn).
    comic = Image.new("RGBA", art.size, (0, 0, 0, 0))
    rod = art.copy()
    cx0, cy0 = COMIC_REGION
    comic.paste(art.crop((cx0, cy0, size, size)), (cx0, cy0))
    ImageDraw.Draw(rod).rectangle((cx0, cy0, size, size), fill=(0, 0, 0, 0))
    ImageDraw.Draw(rod).rectangle((LINE_STRIP[0], LINE_TOP, LINE_STRIP[1], cy0), fill=(0, 0, 0, 0))

    backdrop = Image.new("RGBA", art.size, (*teal, 255))
    # The end: the artwork as drawn (its own line) on the teal.
    at_rest = backdrop.copy()
    at_rest.alpha_composite(art)
    water_back = shade(teal, 1.25)
    water_front = shade(teal, 0.72)

    rng = random.Random(7)
    drops: list[list[float]] = []  # x, y, vx, vy, r
    splashed = False

    def rotate_point(p, centre, degrees):
        a = math.radians(-degrees)  # PIL rotates counter-clockwise
        x, y = p[0] - centre[0], p[1] - centre[1]
        return (centre[0] + x * math.cos(a) - y * math.sin(a), centre[1] + x * math.sin(a) + y * math.cos(a))

    def wave_poly(top, phase, amp):
        pts = [(x, top + amp * math.sin(x / WAVE_LENGTH * 2 * math.pi + phase)) for x in range(0, size + 16, 16)]
        return pts, pts + [(size, size), (0, size)]

    frames = []
    for f in range(TOTAL):
        # The comic's depth below its place, its swing, the rod's tilt and
        # the water's level.
        if f < WAIT_END:
            depth = START_DEPTH
        else:
            depth = START_DEPTH * (1 - ease_out_cubic(progress(f, WAIT_END, PULL_END)))
        t_swing = f - PULL_END
        swing = SWING_DEGREES * math.exp(-t_swing / SWING_DECAY) * math.sin(2 * math.pi * t_swing / SWING_PERIOD) if t_swing > 0 else 0.0
        pull = progress(f, WAIT_END, WAIT_END + 4) * (1 - progress(f, PULL_END - 4, PULL_END + 6))
        tilt = ROD_PULL_TILT * ease_in_out(pull)
        surface = SURFACE_Y + (WATER_GONE_Y - SURFACE_Y) * ease_in_out(progress(f, PULL_END + 2, SWING_END))
        phase = f * WAVE_SPEED

        frame = backdrop.copy()
        draw = ImageDraw.Draw(frame)

        # The back wave, behind everything.
        _, poly = wave_poly(surface - 18, phase + 1.7, WAVE_AMPLITUDE * 0.8)
        draw.polygon(poly, fill=(*water_back, 255))

        # The line, from the (tilted) tip to the hook's eye.
        tip = rotate_point((LINE_X, LINE_TOP), ROD_BUTT, tilt)
        eye = (LINE_X, HOOK_EYE_Y + depth)
        draw.line([tip, eye], fill=(*cream, 255), width=LINE_HALF_WIDTH * 2)

        # The comic, lowered and swinging about the hook's eye.
        moved = comic.rotate(swing, resample=Image.BICUBIC, center=(LINE_X, HOOK_EYE_Y), translate=(0, depth))
        frame.alpha_composite(moved)

        # The front water, over the comic below the surface.
        crest, poly = wave_poly(surface, phase, WAVE_AMPLITUDE)
        draw.polygon(poly, fill=(*water_front, 255))
        draw.line(crest, fill=(*cream, 255), width=CREST_WIDTH)

        # The rod, held above the water.
        frame.alpha_composite(rod.rotate(tilt, resample=Image.BICUBIC, center=ROD_BUTT))

        # The splash as the hook breaks the surface; drips as it rises.
        comic_bottom = 802 + depth
        if not splashed and HOOK_EYE_Y + depth < surface:
            splashed = True
            for _ in range(DROPS):
                drops.append([LINE_X + rng.uniform(-150, 110), surface, rng.uniform(-5, 5), rng.uniform(-30, -16), rng.uniform(7, 13)])
        if splashed and comic_bottom < surface and f < PULL_END + 8 and f % 2 == 0:
            drops.append([rng.uniform(600, 840), comic_bottom, 0, rng.uniform(0, 3), rng.uniform(5, 8)])
        for d in drops:
            d[0] += d[2]
            d[1] += d[3]
            d[3] += GRAVITY
        drops[:] = [d for d in drops if d[1] < surface + 6]
        for x, y, _, _, r in drops:
            draw.ellipse((x - r, y - r * 1.3, x + r, y + r * 1.3), fill=(*cream, 255))

        # The end blends into the artwork as drawn.
        blend = progress(f, TOTAL - BLEND_FRAMES - 1, TOTAL - 1)
        if blend > 0:
            frame = Image.blend(frame, at_rest, blend)

        frames.append(frame.convert("RGB").resize((OUT_SIZE, OUT_SIZE), Image.LANCZOS))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    paletted = [fr.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for fr in frames]
    durations = [FRAME_MS] * (TOTAL - 1) + [HOLD_MS]
    # No loop count: it plays once, as a splash does.
    paletted[0].save(out_path, save_all=True, append_images=paletted[1:], duration=durations, optimize=True, disposal=1)
    print(f"{TOTAL} frames, {sum(durations) / 1000:.1f} s -> {out_path}")


if __name__ == "__main__":
    main()
