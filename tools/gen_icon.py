"""
Generates the Sandbadnet launcher icon (legacy + adaptive) directly from the
app's design tokens, so there's no external asset dependency. Run with:

    python3 tools/gen_icon.py

from the project root. Requires Pillow (pip install pillow).
"""
import math
import os

from PIL import Image, ImageDraw

INK = (21, 18, 15, 255)
SAND = (217, 161, 91, 255)
SAND_BRIGHT = (240, 189, 120, 255)
EMBER = (226, 112, 63, 255)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")

LEGACY_SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
# Adaptive icons are drawn on a 108dp canvas with content kept inside the
# inner ~66dp "safe zone" so launchers can mask/crop the outer ring.
ADAPTIVE_SIZES = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def draw_mark(size, content_ratio):
    """Draws the Sandbadnet beacon mark (a signal droplet with a core dot)
    centered in a transparent canvas of `size`, scaled to `content_ratio`
    of the canvas."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    c = size / 2
    r = size * content_ratio / 2

    # Radial-ish gradient ring (approximated with concentric arcs) standing
    # in for the CSS conic/radial gradient used in the HTML mark.
    steps = 48
    for i in range(steps):
        t = i / steps
        color = lerp(SAND, EMBER, t)
        bbox = [c - r, c - r, c + r, c + r]
        draw.arc(bbox, start=360 * t, end=360 * (t + 1 / steps) + 1, fill=color, width=max(2, int(size * 0.05)))

    # Droplet / beacon body.
    body_r = r * 0.66
    draw.ellipse([c - body_r, c - body_r * 0.86, c + body_r, c + body_r * 1.06], fill=SAND)
    # Point of the droplet, pointing down (mirrors the location-pin glyph
    # used for the "connect" icon in the app).
    tip = [
        (c - body_r * 0.62, c + body_r * 0.32),
        (c + body_r * 0.62, c + body_r * 0.32),
        (c, c + body_r * 1.55),
    ]
    draw.polygon(tip, fill=SAND)

    # Inner core dot.
    dot_r = body_r * 0.34
    draw.ellipse([c - dot_r, c - dot_r * 1.05, c + dot_r, c + dot_r * 0.95], fill=INK)

    return img


def build_legacy():
    for folder, px in LEGACY_SIZES.items():
        out_dir = os.path.join(RES, folder)
        os.makedirs(out_dir, exist_ok=True)
        canvas = Image.new("RGBA", (px, px), INK)
        mark = draw_mark(px, content_ratio=0.72)
        canvas.alpha_composite(mark)
        canvas.save(os.path.join(out_dir, "ic_launcher.png"))
    print("legacy mipmaps written")


def build_adaptive():
    for folder, px in ADAPTIVE_SIZES.items():
        out_dir = os.path.join(RES, folder)
        os.makedirs(out_dir, exist_ok=True)

        bg = Image.new("RGBA", (px, px), INK)
        bg.save(os.path.join(out_dir, "ic_launcher_background.png"))

        fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        mark = draw_mark(px, content_ratio=0.42)  # smaller: adaptive icons get cropped/masked
        fg.alpha_composite(mark)
        fg.save(os.path.join(out_dir, "ic_launcher_foreground.png"))
    print("adaptive layers written")


def write_adaptive_xml():
    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as f:
        f.write(xml)
    print("adaptive-icon xml written")


if __name__ == "__main__":
    build_legacy()
    build_adaptive()
    write_adaptive_xml()
    print("Done. Icon reflects the Sandbadnet sand/ember beacon mark on the ink background.")
