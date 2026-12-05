"""Render the eight collection covers.

Each cover is an original, textless 800x450 mood plate drawn with Pillow from
simple geometry and gradients: a silhouette motif, a single warm light and a
grain pass. Titles, authors and rights labels are drawn by the UI, never baked
into the image, so they stay translatable.

    python tools/generate_episode_covers.py
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "textures" / "covers"
W, H = 800, 450

# bg top, bg bottom, warm light, accent
PALETTES = {
    "folk_01": ((12, 18, 20), (34, 26, 18), (255, 178, 96), (150, 62, 40)),
    "folk_02": ((10, 14, 24), (28, 24, 34), (235, 196, 118), (108, 84, 140)),
    "folk_03": ((9, 18, 14), (26, 32, 20), (206, 226, 150), (86, 108, 62)),
    "folk_04": ((14, 15, 20), (34, 32, 34), (214, 220, 226), (92, 98, 112)),
    "folk_05": ((16, 12, 14), (36, 24, 22), (250, 196, 120), (128, 48, 44)),
    "folk_06": ((10, 14, 26), (30, 30, 44), (206, 214, 244), (78, 88, 128)),
    "folk_07": ((18, 12, 10), (44, 26, 18), (255, 158, 82), (168, 62, 32)),
    "folk_08": ((12, 16, 14), (30, 30, 22), (226, 214, 176), (96, 88, 64)),
}


def gradient(top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    img = Image.new("RGB", (W, H), top)
    draw = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        colour = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        draw.line([(0, y), (W, y)], fill=colour)
    return img


def glow(img: Image.Image, centre: tuple[int, int], radius: int, colour: tuple[int, int, int], strength: float) -> None:
    layer = Image.new("RGB", (W, H), (0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for step in range(12, 0, -1):
        r = int(radius * step / 12)
        amount = strength * (1 - step / 13)
        fill = tuple(int(colour[i] * amount) for i in range(3))
        draw.ellipse([centre[0] - r, centre[1] - r, centre[0] + r, centre[1] + r], fill=fill)
    layer = layer.filter(ImageFilter.GaussianBlur(radius // 3))
    img.paste(Image.blend(img, Image.blend(img, layer, 0.55), 0.9), (0, 0))


def grain(img: Image.Image, seed: int) -> None:
    rng = random.Random(seed)
    px = img.load()
    for _ in range(W * H // 5):
        x, y = rng.randrange(W), rng.randrange(H)
        r, g, b = px[x, y]
        d = rng.randint(-9, 9)
        px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)))


def motif(key: str, draw: ImageDraw.ImageDraw, accent: tuple[int, int, int], warm: tuple[int, int, int]) -> None:
    ink = (8, 9, 10)
    if key == "folk_01":  # tank tree with a hollow and a bangle glint
        draw.rectangle([70, 180, 130, 450], fill=ink)
        draw.ellipse([20, 60, 240, 230], fill=ink)
        draw.ellipse([92, 124, 140, 186], fill=(16, 20, 18))
        draw.ellipse([126, 148, 140, 162], outline=warm, width=3)
        draw.line([(0, 372), (800, 360)], fill=(22, 28, 28), width=26)
        for i in range(5):
            draw.arc([300 + i * 90, 330, 420 + i * 90, 400], 200, 340, fill=(40, 54, 50), width=2)
    elif key == "folk_02":  # open jewel box, necklace spilled
        draw.polygon([(260, 300), (540, 300), (570, 380), (230, 380)], fill=ink)
        draw.rectangle([250, 236, 550, 302], fill=(30, 24, 22))
        draw.rectangle([262, 248, 538, 292], fill=(58, 42, 28))
        for i in range(9):
            x = 300 + i * 26
            y = 392 + int(math.sin(i) * 10)
            draw.ellipse([x, y, x + 12, y + 12], fill=warm)
            draw.arc([x - 4, y - 14, x + 16, y + 6], 180, 350, fill=accent, width=2)
    elif key == "folk_03":  # banyan: trunk and hanging roots
        draw.rectangle([380, 40, 440, 450], fill=ink)
        for i in range(14):
            x = 150 + i * 38
            draw.line([(x, 70 + (i % 3) * 12), (x + 18, 260 + (i % 4) * 20)], fill=(18, 24, 18), width=3)
        draw.ellipse([180, 10, 640, 130], fill=(12, 20, 14))
        draw.ellipse([352, 250, 392, 292], outline=warm, width=2)
    elif key == "folk_04":  # hanging skeleton, ribcage
        draw.line([(400, 0), (400, 70)], fill=(70, 74, 82), width=3)
        draw.ellipse([362, 70, 438, 146], fill=(26, 28, 32))
        draw.rectangle([392, 146, 408, 330], fill=(30, 32, 36))
        for i in range(6):
            y = 176 + i * 24
            draw.arc([330 - i * 6, y, 470 + i * 6, y + 30], 190, 350, fill=(52, 56, 64), width=4)
        draw.line([(400, 330), (360, 420)], fill=(34, 36, 40), width=6)
        draw.line([(400, 330), (444, 420)], fill=(34, 36, 40), width=6)
    elif key == "folk_05":  # two identical silhouettes, one thin as smoke
        for i, alpha in enumerate((255, 150)):
            x = 300 + i * 200
            shade = tuple(int(10 + (255 - 10) * (alpha / 255) * 0.12) for _ in range(3))
            draw.ellipse([x - 34, 140, x + 34, 208], fill=shade)
            draw.polygon([(x - 56, 420), (x - 34, 208), (x + 34, 208), (x + 56, 420)], fill=shade)
        draw.line([(330, 250), (450, 250)], fill=accent, width=2)
    elif key == "folk_06":  # marble arches and a dry fountain
        for i in range(4):
            x = 60 + i * 190
            draw.rectangle([x, 120, x + 40, 450], fill=(22, 24, 34))
            draw.arc([x - 60, 40, x + 100, 200], 180, 360, fill=(28, 30, 42), width=16)
        draw.ellipse([330, 340, 470, 392], outline=(60, 64, 82), width=4)
        draw.line([(400, 300), (400, 360)], fill=(50, 54, 70), width=6)
    elif key == "folk_07":  # pyre and a walking figure
        draw.polygon([(120, 420), (260, 420), (190, 330)], fill=(30, 18, 12))
        for i in range(5):
            x = 150 + i * 24
            draw.polygon([(x, 330), (x + 12, 250 - i * 8), (x + 24, 330)], fill=(120, 50, 24))
        draw.ellipse([540, 160, 600, 220], fill=ink)
        draw.polygon([(520, 420), (560, 220), (600, 420)], fill=ink)
    else:  # folk_08 — bone field under a low moon
        for i in range(18):
            x = 40 + i * 42
            y = 350 + (i * 37) % 60
            draw.line([(x, y), (x + 26, y - 6)], fill=(120, 116, 98), width=4)
            draw.ellipse([x - 6, y - 10, x + 2, y - 2], fill=(130, 126, 106))
        draw.ellipse([586, 40, 686, 140], fill=(60, 60, 48))
    dark = Image.new("RGB", (W, H), (0, 0, 0))
    _ = dark  # palette anchor, kept for readability of the module


def render(key: str) -> None:
    top, bottom, warm, accent = PALETTES[key]
    img = gradient(top, bottom)
    glow(img, (W // 2, int(H * 0.72)), 260, warm, 0.55)
    layer = Image.new("RGB", (W, H), (0, 0, 0))
    draw = ImageDraw.Draw(layer)
    motif(key, draw, accent, warm)
    img = Image.composite(layer, img, layer.convert("L").point(lambda v: 255 if v > 8 else 0))
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, H - 6, W, H], fill=accent)
    grain(img, sum(ord(c) for c in key))
    OUT.mkdir(parents=True, exist_ok=True)
    img = ImageEnhance.Brightness(img).enhance(1.45)
    img = ImageEnhance.Contrast(img).enhance(1.08)
    img.save(OUT / f"{key}.png")


def main() -> int:
    for key in PALETTES:
        render(key)
        print(f"cover {key}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
