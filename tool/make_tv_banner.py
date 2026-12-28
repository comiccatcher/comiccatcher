"""Makes the Android TV home screen banner from the app icon (needs Pillow).

  python tool/make_tv_banner.py assets/icon_foreground.png

writes android/app/src/main/res/drawable-xhdpi/tv_banner.png: 320 x 180
(Android TV's banner size), the icon's drawing (cropped from its
transparent margin) on the icon's teal at the left, and the app's name
beside it in white.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SIZE = (320, 180)
ICON = 120
MARGIN = 18
NAME = "ComicCatcher"
FONT = "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
# The icon's own background (as in windows_installer_art.py).
TEAL = (9, 103, 128)
WHITE = (255, 255, 255)

out = Path(__file__).resolve().parent.parent / "android" / "app" / "src" / "main" / "res" / "drawable-xhdpi"
icon = Image.open(sys.argv[1]).convert("RGBA")
icon = icon.crop(icon.getbbox())
icon.thumbnail((ICON, ICON), Image.LANCZOS)

banner = Image.new("RGB", SIZE, TEAL)
banner.paste(icon, (MARGIN + (ICON - icon.width) // 2, (SIZE[1] - icon.height) // 2), icon)

# The name, as large as fits beside the icon.
draw = ImageDraw.Draw(banner)
left = MARGIN + ICON + MARGIN // 2
room = SIZE[0] - left - MARGIN // 2
size = 40
while size > 10:
    font = ImageFont.truetype(FONT, size)
    box = draw.textbbox((0, 0), NAME, font=font)
    if box[2] - box[0] <= room:
        break
    size -= 1
box = draw.textbbox((0, 0), NAME, font=font)
draw.text((left - box[0], (SIZE[1] - (box[3] - box[1])) // 2 - box[1]), NAME, font=font, fill=WHITE)

out.mkdir(parents=True, exist_ok=True)
banner.save(out / "tv_banner.png")
