"""Builds store/feature_graphic_1024x500.png and store/icon_512.png.

Reuses the icon artwork from draw_icon.py. Text set in Inter Display (system
font, used only to render this image; nothing is bundled in the app).
Run: python3 tool/draw_store_art.py
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import draw_icon as art  # noqa: E402

STORE = os.path.join(os.path.dirname(__file__), "..", "store")
BOLD = "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
SEMI = "/usr/share/fonts/opentype/inter/Inter-SemiBold.otf"


def tile(d, x, y, side, letter, font):
    d.rounded_rectangle([x, y + side * 0.09, x + side, y + side * 1.09], radius=side * 0.2, fill=art.CINNAMON)
    d.rounded_rectangle([x, y, x + side, y + side], radius=side * 0.2, fill=art.TILE, outline=art.COPPER, width=max(2, int(side * 0.06)))
    d.text((x + side / 2, y + side / 2), letter, font=font, fill=art.COCOA, anchor="mm")


def feature():
    S = 2
    W, H = 1024 * S, 500 * S
    img = Image.new("RGBA", (W, H), art.CREAM)
    d = ImageDraw.Draw(img)
    # Warm stripe band behind the art on the right.
    d.ellipse([W * 0.56, -H * 0.25, W * 1.25, H * 1.25], fill=(252, 226, 170, 255))
    art.draw_art(img, int(W * 0.64), int(H * 0.1), int(H * 0.8))
    d = ImageDraw.Draw(img)

    title = ImageFont.truetype(BOLD, 104 * S)
    tag = ImageFont.truetype(SEMI, 34 * S)
    small = ImageFont.truetype(BOLD, 30 * S)
    x0 = 60 * S
    d.text((x0, 105 * S), "Whiskword", font=title, fill=art.COCOA)
    d.text((x0 + 4 * S, 245 * S), "Unscramble the kitchen", font=tag, fill=art.CINNAMON)
    d.text((x0 + 4 * S, 290 * S), "before the pot boils over!", font=tag, fill=art.CINNAMON)
    for i, ch in enumerate("SPOON"):
        tile(d, x0 + i * 66 * S, 360 * S, 54 * S, ch, small)
    img = img.resize((1024, 500), Image.LANCZOS).convert("RGB")
    img.save(os.path.join(STORE, "feature_graphic_1024x500.png"))
    # Report text extents so overlaps can be checked.
    return d.textbbox((x0, 105 * S), "Whiskword", font=title)


if __name__ == "__main__":
    os.makedirs(STORE, exist_ok=True)
    print("title bbox (2x):", feature(), "art starts x =", int(1024 * 2 * 0.64))
    Image.open(os.path.join(os.path.dirname(__file__), "..", "assets", "icon", "icon.png")).convert("RGBA").resize((512, 512), Image.LANCZOS).save(os.path.join(STORE, "icon_512.png"))
