"""Makes the Windows installer's pictures from the app icon (needs Pillow).

  python tool/windows_installer_art.py <icon.png, ideally 1024 px>

writes windows/packaging/installer_dialog.bmp (Welcome and Finish pages:
the left 164 px show, on the icon's teal) and installer_banner.bmp (the
other pages' top banner: the icon at its right end). Sizes are WiX's.
"""

import sys
from pathlib import Path

from PIL import Image

DIALOG_SIZE = (493, 312)
DIALOG_PANEL_WIDTH = 164
DIALOG_ICON = 120
BANNER_SIZE = (493, 58)
BANNER_ICON = 46
BANNER_MARGIN = 6
# The icon's own background (sampled from it).
TEAL = (9, 103, 128)
WHITE = (255, 255, 255)

out = Path(__file__).resolve().parent.parent / "windows" / "packaging"
icon = Image.open(sys.argv[1]).convert("RGBA")


def paste_icon(canvas, size, centre):
    small = icon.resize((size, size), Image.LANCZOS)
    canvas.paste(small, (centre[0] - size // 2, centre[1] - size // 2), small)


dialog = Image.new("RGB", DIALOG_SIZE, WHITE)
dialog.paste(TEAL, (0, 0, DIALOG_PANEL_WIDTH, DIALOG_SIZE[1]))
paste_icon(dialog, DIALOG_ICON, (DIALOG_PANEL_WIDTH // 2, DIALOG_SIZE[1] // 2))
dialog.save(out / "installer_dialog.bmp")

banner = Image.new("RGB", BANNER_SIZE, WHITE)
paste_icon(banner, BANNER_ICON, (BANNER_SIZE[0] - BANNER_MARGIN - BANNER_ICON // 2, BANNER_SIZE[1] // 2))
banner.save(out / "installer_banner.bmp")
print("Wrote", out / "installer_dialog.bmp", "and", out / "installer_banner.bmp")
