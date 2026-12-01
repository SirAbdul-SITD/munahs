"""Draws the Whiskword launcher icon: a letter tile and a whisk over a red
mixing bowl, on a butter-yellow plate. Rendered 4x then downsampled.

Run: python3 tool/draw_icon.py
"""
import math
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "icon")
SS = 4
CREAM = (255, 244, 224, 255)
BUTTER = (246, 196, 83, 255)
TOMATO = (226, 85, 59, 255)
TOMATO_DARK = (186, 62, 42, 255)
COCOA = (74, 44, 33, 255)
STEEL = (125, 139, 153, 255)
STEEL_LIGHT = (201, 211, 220, 255)
TILE = (255, 231, 184, 255)
COPPER = (201, 115, 58, 255)
CINNAMON = (139, 90, 60, 255)


def rot(points, cx, cy, ang):
    c, s = math.cos(ang), math.sin(ang)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in points]


def thick_curve(d, pts, width, fill):
    d.line(pts, fill=fill, width=int(width), joint="curve")
    r = width / 2
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def bezier(p0, p1, p2, p3, steps=60):
    out = []
    for i in range(steps + 1):
        t = i / steps
        a = (1 - t) ** 3
        b = 3 * (1 - t) ** 2 * t
        c = 3 * (1 - t) * t ** 2
        e = t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + e * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + e * p3[1]))
    return out


def draw_art(img, ox, oy, size, plate=True):
    """Draws the artwork into the square (ox, oy, size)."""
    d = ImageDraw.Draw(img)
    S = size

    def P(x, y):
        return (ox + x * S, oy + y * S)

    if plate:
        d.ellipse([*P(0.0, 0.0), *P(1.0, 1.0)], fill=BUTTER)
        w = S * 0.03
        d.ellipse([ox + w / 2, oy + w / 2, ox + S - w / 2, oy + S - w / 2], outline=COPPER, width=int(w))

    # Whisk, leaning right, behind the bowl rim.
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    hx, hy = P(0.64, 0.06)
    handle = [(hx - S * 0.04, hy), (hx + S * 0.04, hy), (hx + S * 0.032, hy + S * 0.16), (hx - S * 0.032, hy + S * 0.16)]
    ld.polygon(handle, fill=COCOA)
    ld.ellipse([hx - S * 0.04, hy - S * 0.04, hx + S * 0.04, hy + S * 0.04], fill=COCOA)
    ld.rounded_rectangle([hx - S * 0.04, hy + S * 0.15, hx + S * 0.04, hy + S * 0.19], radius=S * 0.01, fill=STEEL_LIGHT)
    neck = (hx, hy + S * 0.18)
    tip = P(0.64, 0.60)
    for spread in (0.045, 0.095, 0.145):
        loop = bezier(neck, (hx - S * spread * 1.9, hy + S * 0.36), (hx - S * spread * 1.6, tip[1] + S * 0.01), tip)
        loop += bezier(tip, (hx + S * spread * 1.6, tip[1] + S * 0.01), (hx + S * spread * 1.9, hy + S * 0.36), neck)[1:]
        thick_curve(ld, loop, S * 0.018, STEEL)
    layer = layer.rotate(-20, center=P(0.64, 0.55), resample=Image.BICUBIC)
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)

    # Bowl: a half-ellipse with a cream rim and a highlight stripe.
    bx0, by0 = P(0.15, 0.50)
    bx1, by1 = P(0.85, 0.86)
    d.chord([bx0, by0 - (by1 - by0), bx1, by1], 0, 180, fill=TOMATO)
    # Shadow band along the bottom curve and a highlight arc on the left side.
    d.arc([bx0 + S * 0.01, by0 - (by1 - by0) + S * 0.01, bx1 - S * 0.01, by1 - S * 0.01], 40, 140, fill=TOMATO_DARK, width=int(S * 0.035))
    d.arc([bx0 + S * 0.06, by0 - (by1 - by0) + S * 0.06, bx1 - S * 0.06, by1 - S * 0.07], 128, 162, fill=(255, 251, 243, 230), width=int(S * 0.03))
    d.rounded_rectangle([bx0 - S * 0.03, by0 - S * 0.035, bx1 + S * 0.03, by0 + S * 0.035], radius=S * 0.035, fill=CREAM)
    d.ellipse([bx0 + S * 0.02, by0 - S * 0.018, bx1 - S * 0.02, by0 + S * 0.018], fill=TILE)

    # Big letter tile "W" hopping out of the bowl.
    side = S * 0.34
    cx, cy = P(0.34, 0.33)
    tile = Image.new("RGBA", img.size, (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    r = side * 0.2
    td.rounded_rectangle([cx - side / 2, cy - side / 2 + side * 0.09, cx + side / 2, cy + side / 2 + side * 0.09], radius=r, fill=CINNAMON)
    td.rounded_rectangle([cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2], radius=r, fill=TILE, outline=COPPER, width=int(side * 0.06))
    # The W, drawn as a thick zig-zag stroke.
    w = side * 0.58
    h = side * 0.5
    pts = [(cx - w / 2, cy - h / 2), (cx - w / 4, cy + h / 2), (cx, cy - h / 6), (cx + w / 4, cy + h / 2), (cx + w / 2, cy - h / 2)]
    td.line(pts, fill=COCOA, width=int(side * 0.12), joint="curve")
    for x, y in (pts[0], pts[-1]):
        rr = side * 0.06
        td.ellipse([x - rr, y - rr, x + rr, y + rr], fill=COCOA)
    tile = tile.rotate(12, center=(cx, cy), resample=Image.BICUBIC)
    img.alpha_composite(tile)

    # Two small flying tiles for a sense of motion.
    for (tx, ty, ts, ang) in ((0.03, 0.43, 0.09, -18), (0.42, 0.03, 0.08, 14)):
        small = Image.new("RGBA", img.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(small)
        scx, scy = P(tx + ts / 2, ty + ts / 2)
        sside = S * ts
        sd.rounded_rectangle([scx - sside / 2, scy - sside / 2, scx + sside / 2, scy + sside / 2], radius=sside * 0.22, fill=TILE, outline=COPPER, width=max(1, int(sside * 0.08)))
        small = small.rotate(ang, center=(scx, scy), resample=Image.BICUBIC)
        img.alpha_composite(small)


def render(full_bleed):
    big = 1024 * SS
    img = Image.new("RGBA", (big, big), CREAM if full_bleed else (0, 0, 0, 0))
    if full_bleed:
        pad = big * 0.07
        draw_art(img, pad, pad, big - 2 * pad)
    else:
        # Adaptive foreground: keep the art inside the central ~62%.
        inner = big * 0.60
        draw_art(img, (big - inner) / 2, (big - inner) / 2, inner)
    return img.resize((1024, 1024), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    render(True).save(os.path.join(OUT, "icon.png"))
    render(False).save(os.path.join(OUT, "icon_foreground.png"))
    print("icons written")
