#!/usr/bin/env python3
"""WHO GOES THERE? - original art generator.

Every visual asset in assets/textures is generated here from code, which keeps the
project licensing clean (original work, CC0 / project-owned) and lets the art
direction be tuned without external tools.

Usage:  python3 tools/generate_art.py
Requires: pillow, numpy
"""

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1600, 900

INK = (8, 10, 12)
BLUE = (14, 26, 34)
CRIMSON = (110, 18, 28)
WARM = (58, 40, 24)


# ---------------------------------------------------------------------------
# Core helpers
# ---------------------------------------------------------------------------

def gradient(top, bottom, w=W, h=H):
    t = np.linspace(0.0, 1.0, h)[:, None, None]
    top = np.array(top, dtype=np.float32)
    bottom = np.array(bottom, dtype=np.float32)
    arr = top * (1.0 - t) + bottom * t
    return Image.fromarray(np.repeat(arr, w, axis=1).astype(np.uint8))


def hue_gradient(stops, w=W, h=H):
    """Vertical multi-stop gradient. stops = [(pos, rgb), ...]"""
    ys = np.linspace(0.0, 1.0, h)
    arr = np.zeros((h, w, 3), dtype=np.float32)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        m = (ys >= p0) & (ys <= p1)
        if not m.any():
            continue
        local = ((ys[m] - p0) / max(p1 - p0, 1e-5))[:, None]
        seg = np.array(c0, dtype=np.float32) * (1 - local) + np.array(c1, dtype=np.float32) * local
        arr[m] = seg[:, None, :]
    return Image.fromarray(arr.astype(np.uint8))


def layer():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def add_glow(base, draw_fn, blur=60, intensity=1.0, color=(255, 190, 130, 255)):
    glow = layer()
    d = ImageDraw.Draw(glow)
    draw_fn(d, glow, color)
    glow = glow.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(glow).astype(np.float32) / 255.0
    g = a[..., :3] * a[..., 3:4] * intensity
    b = np.asarray(base.convert("RGB")).astype(np.float32)
    out = 255.0 - (255.0 - b) * (1.0 - g)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def soft_shape(base, draw_fn, blur=1.5):
    sh = layer()
    d = ImageDraw.Draw(sh)
    draw_fn(d, sh)
    if blur:
        sh = sh.filter(ImageFilter.GaussianBlur(blur))
    return Image.alpha_composite(base.convert("RGBA"), sh).convert("RGB")


def vignette(arr, strength=0.9, power=1.7):
    yy, xx = np.mgrid[0:arr.shape[0], 0:arr.shape[1]]
    h, w = arr.shape[:2]
    d = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    v = np.clip(1.0 - strength * np.clip(d - 0.30, 0, None) ** power, 0.0, 1.0)
    return arr * v[..., None]


def finish(img, seed=1, vig=0.8, grain=4.0, aberration=1, lift=(0, 0, 0), exposure=1.55, gamma=0.88):
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    if aberration:
        r = np.roll(arr[..., 0], aberration, axis=1)
        b = np.roll(arr[..., 2], -aberration, axis=1)
        arr = np.stack([r, arr[..., 1], b], axis=-1)
    lum = arr.mean(axis=2, keepdims=True) / 255.0
    shadows = (1.0 - lum) ** 2
    # Cool shadows, slightly warm mid/highlights.
    arr = arr + shadows * np.array([-4.0, 2.0, 14.0])
    arr *= exposure
    arr = 255.0 * np.power(np.clip(arr, 0, 255) / 255.0, gamma)
    grad = np.linspace(0, 1, arr.shape[0])[:, None, None]
    arr = arr + grad * np.array(lift, dtype=np.float32)
    arr = vignette(arr, vig)
    rng = np.random.default_rng(seed)
    arr += rng.normal(0, grain, (arr.shape[0], arr.shape[1], 1))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def rain_lines(w, h, count, seed, angle=0.16, bright=90, blur=0.7):
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    rng = random.Random(seed)
    for _ in range(count):
        x = rng.uniform(-20, w)
        y = rng.uniform(-30, h)
        ln = rng.uniform(18, 90)
        a = rng.randint(25, bright)
        d.line([(x, y), (x + ln * angle, y + ln)], fill=a, width=rng.choice([1, 1, 2]))
    return mask.filter(ImageFilter.GaussianBlur(blur))


def rain_window(base, rect, seed=3, glass=(18, 38, 48), glow=(74, 122, 148), lit=0.55):
    x0, y0, x1, y1 = rect
    w, h = x1 - x0, y1 - y0
    glass_img = gradient((int(glass[0] * 1.6 + 14), int(glass[1] * 1.7 + 16), int(glass[2] * 1.8 + 18)),
                         glass, w, h)
    glass_rgba = glass_img.convert("RGBA")
    mask = rain_lines(w, h, int(w * h / 5200), seed, bright=110)
    streak = Image.new("RGBA", (w, h), (150, 195, 215, 0))
    streak.putalpha(mask)
    glass_rgba = Image.alpha_composite(glass_rgba, streak)

    # faint interior reflection band
    rd = ImageDraw.Draw(glass_rgba)
    rd.rectangle([0, int(h * 0.45), w, int(h * 0.52)], fill=(90, 120, 135, 16))

    base.paste(glass_rgba, (x0, y0), glass_rgba)

    def glow_fn(d, _img, _c):
        d.rectangle(rect, fill=(*glow, 90))

    base = add_glow(base, glow_fn, blur=110, intensity=lit)

    # frame + mullions
    def frame(d, _img):
        d.rectangle(rect, outline=(16, 18, 20, 255), width=10)
        mx = x0 + w // 2
        my = y0 + h // 2
        d.rectangle([mx - 4, y0, mx + 4, y1], fill=(14, 16, 18, 255))
        d.rectangle([x0, my - 4, x1, my + 4], fill=(14, 16, 18, 255))
        d.line([x0, y1, x1, y1], fill=(3, 4, 5, 255), width=14)

    return soft_shape(base, frame, blur=0.8)


def floor_pool(base, poly, color=(70, 110, 135), alpha=34, blur=70):
    def fn(d, _img, _c):
        d.polygon(poly, fill=(*color, alpha))

    return add_glow(base, fn, blur=blur, intensity=1.0, color=(*color, 255))


def frame_on_wall(base, rect, photo_color, tilt=False):
    x0, y0, x1, y1 = rect
    inner = Image.new("RGBA", (max(2, x1 - x0), max(2, y1 - y0)), (*photo_color, 255))
    # grainy old photo
    arr = np.asarray(inner.convert("RGB")).astype(np.float32)
    rng = np.random.default_rng(abs(x0 + y0) + 7)
    arr += rng.normal(0, 9, arr.shape[:2])[..., None]
    arr *= np.linspace(0.85, 0.5, arr.shape[0])[:, None, None]
    inner = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).convert("RGBA")
    if tilt:
        inner = inner.rotate(-1.6, resample=Image.BICUBIC, expand=False)
    base = base.convert("RGBA")
    base.paste(inner, (x0 + 7, y0 + 7), inner)
    d = ImageDraw.Draw(base)
    d.rectangle(rect, outline=(34, 26, 20, 255), width=7)
    d.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], outline=(52, 40, 30, 255), width=2)
    return base.convert("RGB")


# ---------------------------------------------------------------------------
# Rooms
# ---------------------------------------------------------------------------

def bedroom():
    img = hue_gradient([(0.0, (6, 9, 12)), (0.55, (11, 17, 22)), (0.68, (9, 13, 17)), (1.0, (4, 5, 7))])
    d = ImageDraw.Draw(img)
    # wall panelling
    for x in range(0, W, 220):
        d.line([(x, 0), (x, 640)], fill=(3, 5, 7), width=2)
    d.line([(0, 640), (W, 640)], fill=(3, 5, 7), width=4)

    img = rain_window(img, (150, 150, 620, 600), seed=11)
    # light spill on floor
    img = floor_pool(img, [(150, 640), (700, 640), (1050, 900), (60, 900)], alpha=42, blur=80)

    # doorway (back, left of bed)
    def door(dr, _i):
        dr.rectangle([700, 300, 850, 660], fill=(3, 4, 6, 255))
        dr.rectangle([700, 300, 850, 660], outline=(24, 20, 18, 255), width=6)
        dr.rectangle([700, 636, 850, 660], fill=(80, 96, 104, 60))

    img = soft_shape(img, door, blur=1.2)

    # bed: headboard against the wall, mattress and thrown-back blanket
    def bed(dr, _i):
        dr.rounded_rectangle([840, 430, 1600, 720], radius=18, fill=(24, 22, 22, 255))
        dr.polygon([(840, 690), (1600, 610), (1600, 900), (790, 900)], fill=(13, 14, 17, 255))
        dr.polygon([(860, 690), (1600, 620), (1600, 700), (845, 770)], fill=(37, 34, 33, 255))
        # mattress side + sheet rim catching window light
        dr.line([(845, 770), (1600, 700)], fill=(96, 110, 118, 255), width=5)
        dr.line([(855, 690), (1600, 620)], fill=(70, 78, 84, 255), width=3)
        # pillows
        dr.rounded_rectangle([900, 520, 1180, 640], radius=34, fill=(58, 56, 55, 255))
        dr.rounded_rectangle([1200, 512, 1420, 610], radius=28, fill=(50, 49, 49, 255))
        dr.rounded_rectangle([900, 520, 1180, 600], radius=30, fill=(66, 64, 62, 255))
        # blanket folds
        for i in range(9):
            dr.line([(880 + i * 26, 700 + i * 5), (1590, 645 + i * 9)], fill=(24, 22, 22, 255), width=4)

    img = soft_shape(img, bed, blur=1.2)

    # nightstand + phone glow
    def stand(dr, _i):
        dr.rectangle([590, 570, 790, 800], fill=(27, 23, 21, 255))
        dr.rectangle([590, 570, 790, 592], fill=(46, 39, 34, 255))
        dr.rectangle([652, 640, 780, 706], fill=(13, 12, 12, 255))
        dr.line([(590, 790), (790, 780)], fill=(8, 8, 9, 255), width=5)
        dr.ellipse([700, 700, 730, 726], fill=(70, 62, 52, 255))

    img = soft_shape(img, stand, blur=1.0)

    def phone_glow(dr, _i, _c):
        dr.rounded_rectangle([694, 548, 760, 600], radius=5, fill=(150, 190, 205, 255))

    img = add_glow(img, phone_glow, blur=30, intensity=0.75, color=(170, 210, 225, 255))

    img = frame_on_wall(img, (900, 200, 1060, 330), (28, 26, 24), tilt=True)
    img = frame_on_wall(img, (1110, 215, 1240, 330), (22, 22, 21))

    # curtain hint
    def curtain(dr, _i):
        dr.polygon([(110, 120), (210, 140), (150, 640), (60, 660)], fill=(9, 12, 14, 210))
        dr.polygon([(640, 130), (700, 120), (690, 640), (600, 660)], fill=(9, 12, 14, 200))

    img = soft_shape(img, curtain, blur=6)
    return finish(img, seed=21, vig=0.85, grain=3.6)


def living_room():
    img = hue_gradient([(0.0, (7, 10, 13)), (0.5, (12, 17, 21)), (1.0, (5, 6, 8))])
    d = ImageDraw.Draw(img)
    d.line([(0, 660), (W, 660)], fill=(3, 5, 6), width=4)

    img = rain_window(img, (520, 140, 1010, 560), seed=31, glow=(66, 104, 128), lit=0.45)
    img = floor_pool(img, [(520, 660), (1010, 660), (1200, 900), (330, 900)], alpha=20, blur=80)

    # TV with static glow
    def tv(dr, _i):
        dr.rounded_rectangle([70, 380, 430, 690], radius=10, fill=(10, 11, 12, 255))
        dr.rounded_rectangle([96, 400, 404, 648], radius=6, fill=(30, 44, 50, 255))
        dr.rectangle([70, 690, 430, 712], fill=(7, 7, 8, 255))
        # stand legs
        dr.line([(180, 712), (160, 780)], fill=(8, 8, 9, 255), width=7)
        dr.line([(320, 712), (340, 780)], fill=(8, 8, 9, 255), width=7)

    img = soft_shape(img, tv, blur=1.2)

    def tv_glow(dr, _i, _c):
        dr.rectangle([110, 410, 390, 640], fill=(150, 190, 205, 255))

    img = add_glow(img, tv_glow, blur=70, intensity=0.32, color=(170, 205, 220, 255))

    # static band inside the screen
    def static():
        arr = np.zeros((230, 280, 3), dtype=np.float32)
        rng = np.random.default_rng(77)
        arr = rng.normal(70, 42, (230, 280, 1)).repeat(3, axis=2)
        arr[::3, :] *= 0.45
        return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))

    img.paste(static(), (112, 410))

    # sofa
    def sofa(dr, _i):
        dr.rounded_rectangle([1010, 520, 1580, 760], radius=22, fill=(19, 19, 22, 255))
        dr.rounded_rectangle([1030, 470, 1560, 620], radius=28, fill=(24, 24, 27, 255))
        dr.rounded_rectangle([1030, 620, 1560, 760], radius=16, fill=(15, 15, 18, 255))
        for x in [1090, 1250, 1410]:
            dr.rounded_rectangle([x, 486, x + 120, 566], radius=14, fill=(28, 27, 30, 255))
        dr.rounded_rectangle([1010, 596, 1090, 760], radius=14, fill=(17, 17, 20, 255))

    img = soft_shape(img, sofa, blur=1.6)

    img = frame_on_wall(img, (1090, 170, 1230, 330), (26, 24, 22))
    img = frame_on_wall(img, (1270, 190, 1380, 300), (21, 21, 20), tilt=True)
    img = frame_on_wall(img, (1410, 170, 1550, 320), (25, 23, 21))

    # floor lamp warm pool
    def lamp(dr, _i):
        dr.line([(1560, 420), (1575, 800)], fill=(8, 8, 9, 255), width=5)
        dr.polygon([(1500, 360), (1600, 350), (1590, 430), (1510, 430)], fill=(42, 32, 22, 255))

    img = soft_shape(img, lamp, blur=1.4)

    def lamp_glow(dr, _i, _c):
        dr.ellipse([1470, 330, 1620, 460], fill=(255, 190, 120, 255))

    img = add_glow(img, lamp_glow, blur=80, intensity=0.35, color=(255, 190, 120, 255))
    return finish(img, seed=32, vig=1.0, grain=5.5)


def kitchen():
    img = hue_gradient([(0.0, (9, 10, 11)), (0.45, (14, 15, 15)), (1.0, (5, 6, 6))])
    d = ImageDraw.Draw(img)
    # upper cabinets
    for x in range(0, W, 260):
        d.rectangle([x + 8, 80, x + 244, 300], fill=(17, 17, 17), outline=(6, 6, 6), width=4)
        d.line([(x + 126, 100), (x + 126, 280)], fill=(6, 6, 6), width=2)
        d.line([(x + 190, 250), (x + 210, 250)], fill=(48, 42, 36), width=4)

    # fridge
    d.rectangle([50, 300, 360, 800], fill=(20, 21, 23))
    d.rectangle([50, 300, 360, 800], outline=(6, 7, 8), width=5)
    d.line([(50, 470), (360, 470)], fill=(5, 6, 7), width=4)
    d.rectangle([300, 360, 316, 442], fill=(52, 48, 44))
    d.rectangle([300, 500, 316, 600], fill=(52, 48, 44))
    # a single child's magnet photo, slightly crooked
    d.rectangle([96, 520, 168, 596], fill=(40, 36, 32), outline=(12, 12, 12), width=3)

    # counter
    d.rectangle([360, 560, 1600, 620], fill=(26, 24, 22))
    d.rectangle([360, 620, 1600, 820], fill=(13, 13, 14))
    for x in range(380, 1600, 210):
        d.line([(x, 620), (x, 820)], fill=(7, 7, 8), width=3)
    for x in range(390, 1600, 210):
        d.line([(x + 40, 640), (x + 110, 640)], fill=(46, 40, 34), width=4)

    # sink
    d.rounded_rectangle([940, 560, 1210, 640], radius=8, fill=(19, 20, 21))
    d.rounded_rectangle([960, 566, 1190, 626], radius=6, fill=(29, 31, 32))
    d.line([(1075, 560), (1075, 500), (1040, 500)], fill=(60, 60, 58), width=6)

    # two mugs
    d.rounded_rectangle([1300, 512, 1352, 560], radius=6, fill=(33, 30, 28))
    d.ellipse([1348, 522, 1368, 546], outline=(33, 30, 28), width=4)
    d.rounded_rectangle([1380, 514, 1424, 560], radius=6, fill=(24, 22, 21))
    d.ellipse([1372, 524, 1390, 546], outline=(24, 22, 21), width=4)

    # hanging bulb + cone
    def cord(dr, _i):
        dr.line([(880, 0), (880, 150)], fill=(8, 8, 8), width=3)
        dr.ellipse([866, 150, 894, 182], fill=(58, 46, 30))

    img = soft_shape(img, cord, blur=1.0)

    def cone(dr, _i, _c):
        dr.polygon([(806, 190), (954, 190), (1330, 900), (390, 900)], fill=(120, 92, 54, 255))

    img = add_glow(img, cone, blur=110, intensity=0.28, color=(180, 140, 90, 255))

    def bulb(dr, _i, _c):
        dr.ellipse([858, 150, 902, 190], fill=(255, 226, 176, 255))

    img = add_glow(img, bulb, blur=30, intensity=0.9, color=(255, 226, 176, 255))

    # note on the fridge (crimson edge)
    d.rectangle([96, 520, 168, 596], fill=(52, 48, 42), outline=(12, 12, 12), width=3)
    d.line([(106, 540), (158, 540)], fill=(120, 30, 34), width=3)
    d.line([(106, 560), (150, 560)], fill=(92, 88, 80), width=2)
    d.line([(106, 578), (142, 578)], fill=(92, 88, 80), width=2)
    return finish(img, seed=41, vig=1.02, grain=5.5)


def bathroom():
    img = hue_gradient([(0.0, (8, 11, 13)), (0.5, (13, 18, 21)), (1.0, (5, 7, 9))])
    d = ImageDraw.Draw(img)
    # tiles
    for x in range(0, W, 96):
        d.line([(x, 0), (x, 720)], fill=(6, 8, 10), width=2)
    for y in range(0, 720, 96):
        d.line([(0, y), (W, y)], fill=(6, 8, 10), width=2)

    # mirror
    def mirror(dr, _i):
        dr.rectangle([470, 150, 1010, 560], fill=(16, 22, 26, 255))
        dr.rectangle([470, 150, 1010, 560], outline=(7, 9, 11, 255), width=12)
        dr.line([(560, 180), (560, 540)], fill=(24, 32, 36, 255), width=2)
        dr.line([(900, 180), (900, 540)], fill=(24, 32, 36, 255), width=2)
        # reflection of an empty room, a corridor that should not be there
        dr.polygon([(620, 540), (860, 540), (830, 300), (650, 300)], fill=(11, 15, 18, 255))
        dr.polygon([(720, 300), (760, 300), (770, 540), (710, 540)], fill=(5, 7, 8, 255))
        # crack
        dr.line([(700, 170), (744, 300), (706, 420), (760, 552)], fill=(44, 52, 56, 255), width=3)
        dr.line([(744, 300), (880, 340)], fill=(36, 44, 48, 255), width=2)

    img = soft_shape(img, mirror, blur=0.9)

    def mirror_glow(dr, _i, _c):
        dr.rectangle([486, 166, 994, 546], fill=(70, 96, 110, 255))

    img = add_glow(img, mirror_glow, blur=90, intensity=0.22, color=(70, 96, 110, 255))

    # sink
    def sink(dr, _i):
        dr.rounded_rectangle([560, 590, 940, 690], radius=14, fill=(25, 27, 28, 255))
        dr.ellipse([620, 600, 880, 676], fill=(17, 18, 19, 255))
        dr.rectangle([742, 500, 758, 592], fill=(52, 52, 50, 255))
        dr.line([(750, 500), (700, 500)], fill=(52, 52, 50, 255), width=8)
        dr.rectangle([560, 690, 940, 720], fill=(14, 15, 16, 255))

    img = soft_shape(img, sink, blur=1.4)

    # bathtub
    def tub(dr, _i):
        dr.rounded_rectangle([1090, 540, 1580, 760], radius=26, fill=(24, 26, 27, 255))
        dr.rounded_rectangle([1120, 560, 1550, 700], radius=24, fill=(10, 13, 15, 255))
        dr.line([(1090, 700), (1580, 700)], fill=(38, 40, 40, 255), width=4)
        dr.line([(1130, 760), (1110, 810)], fill=(9, 9, 10), width=8)
        dr.line([(1540, 760), (1560, 810)], fill=(9, 9, 10), width=8)

    img = soft_shape(img, tub, blur=1.6)

    # puddle reflection
    def puddle(dr, _i, _c):
        dr.ellipse([640, 800, 1040, 880], fill=(60, 90, 104, 255))

    img = add_glow(img, puddle, blur=50, intensity=0.22, color=(80, 120, 140, 255))

    # single bulb
    def bulb(dr, _i, _c):
        dr.ellipse([250, 120, 300, 170], fill=(255, 214, 160, 255))

    img = add_glow(img, bulb, blur=34, intensity=0.55, color=(255, 214, 160, 255))
    return finish(img, seed=51, vig=1.05, grain=6.0)


def corridor():
    img = hue_gradient([(0.0, (7, 9, 11)), (0.6, (12, 15, 18)), (1.0, (4, 5, 7))])
    d = ImageDraw.Draw(img)
    vp = (800, 420)
    # perspective walls / ceiling / floor
    d.polygon([(0, 0), (W, 0), vp, (vp[0], vp[1] - 120)], fill=(9, 11, 13))
    d.polygon([(0, H), (W, H), vp, (vp[0], vp[1] + 150)], fill=(11, 13, 15))
    for x in [0, 260, 560, 1000, 1320, 1600]:
        d.line([(x, 0), vp], fill=(6, 7, 9), width=3)
        d.line([(x, H), (vp[0] + (x - 800) * 0.08, vp[1] + 150)], fill=(6, 7, 9), width=3)
    for i in range(1, 6):
        t = i / 6.0
        y = vp[1] + 150 + (H - vp[1] - 150) * t ** 1.4
        d.line([(0, y), (W, y)], fill=(7, 8, 10), width=2)

    # doors on both walls, receding
    def door(dr, pts, tone):
        dr.polygon(pts, fill=tone, outline=(4, 5, 6))
        # handle
        cx = sum(p[0] for p in pts) / 4
        cy = sum(p[1] for p in pts) / 4
        dr.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(70, 60, 48))

    door(d, [(60, 250), (215, 300), (215, 700), (60, 760)], (16, 16, 17))
    door(d, [(300, 320), (395, 348), (395, 668), (300, 700)], (14, 14, 15))
    door(d, [(1385, 300), (1540, 250), (1540, 760), (1385, 700)], (15, 15, 16))
    door(d, [(1205, 348), (1300, 320), (1300, 700), (1205, 668)], (13, 13, 14))

    # end door + crimson light
    d.rectangle([716, 330, 884, 640], fill=(9, 9, 10), outline=(3, 4, 4), width=4)
    d.rectangle([716, 620, 884, 640], fill=(72, 20, 24))

    def red(dr, _i, _c):
        dr.rectangle([730, 622, 870, 640], fill=(220, 40, 46, 255))
        dr.ellipse([700, 560, 900, 700], fill=(160, 30, 36, 255))

    img = add_glow(img, red, blur=70, intensity=0.5, color=(200, 40, 46, 255))

    # wall sconce
    def sconce(dr, _i):
        dr.rectangle([368, 240, 392, 268], fill=(46, 38, 28))

    img = soft_shape(img, sconce, blur=1.0)

    def sconce_glow(dr, _i, _c):
        dr.ellipse([300, 200, 470, 380], fill=(255, 190, 120, 255))

    img = add_glow(img, sconce_glow, blur=90, intensity=0.3, color=(255, 190, 120, 255))

    # figure at the end of the hall (barely there)
    def figure(dr, _i):
        dr.ellipse([780, 430, 820, 470], fill=(3, 3, 4, 255))
        dr.polygon([(776, 470), (824, 470), (838, 640), (762, 640)], fill=(3, 3, 4, 255))

    img = soft_shape(img, figure, blur=5)
    return finish(img, seed=61, vig=1.25, grain=6.0)


def front_door():
    img = hue_gradient([(0.0, (9, 10, 11)), (0.5, (15, 16, 17)), (1.0, (5, 6, 7))])
    d = ImageDraw.Draw(img)
    # door
    d.rectangle([360, 20, 1240, 860], fill=(22, 20, 19))
    d.rectangle([360, 20, 1240, 860], outline=(7, 7, 7), width=16)
    for y in [190, 400, 620]:
        d.rectangle([420, y, 1180, y + 180], outline=(12, 11, 11), width=6)
    # peephole
    d.ellipse([786, 330, 826, 370], fill=(4, 4, 5))
    d.ellipse([796, 340, 816, 360], fill=(58, 66, 70))
    # locks
    for y in [300, 360, 420]:
        d.rounded_rectangle([392, y, 448, y + 34], radius=5, fill=(58, 54, 48))
        d.ellipse([404, y + 10, 424, y + 26], fill=(12, 12, 12))
    # chain
    d.line([(1130, 300), (1130, 380)], fill=(70, 64, 56), width=5)
    for i in range(7):
        d.ellipse([1120 + (i % 2) * 8, 300 + i * 12, 1144 + (i % 2) * 8, 314 + i * 12],
                  outline=(88, 80, 68), width=3)
    # light seeping under the door
    d.rectangle([360, 840, 1240, 870], fill=(120, 104, 74))
    # umbrella stand
    d.rectangle([1280, 600, 1400, 860], fill=(14, 14, 15))
    d.line([(1310, 620), (1300, 460)], fill=(30, 28, 26), width=8)
    d.line([(1350, 620), (1368, 470)], fill=(26, 24, 23), width=6)

    def under(dr, _i, _c):
        dr.rectangle([340, 830, 1260, 900], fill=(230, 176, 110, 255))

    img = add_glow(img, under, blur=60, intensity=0.4, color=(230, 176, 110, 255))
    # room behind us reflected on the peephole brass
    def glint(dr, _i, _c):
        dr.ellipse([780, 326, 834, 378], fill=(150, 120, 80, 255))

    img = add_glow(img, glint, blur=24, intensity=0.3, color=(150, 120, 80, 255))
    return finish(img, seed=71, vig=1.15, grain=6.5)


def title_bg():
    img = hue_gradient([(0.0, (10, 13, 16)), (0.45, (17, 21, 24)), (0.72, (12, 15, 18)), (1.0, (5, 6, 8))])
    d = ImageDraw.Draw(img)
    vp = (1030, 450)
    # corridor, vanishing point right of centre so the title sits in shadow on the left
    d.polygon([(0, 0), (W, 0), vp, (vp[0] - 150, vp[1] - 200)], fill=(13, 16, 19))
    d.polygon([(0, H), (W, H), vp, (vp[0] - 150, vp[1] + 220)], fill=(15, 18, 21))
    for x in [160, 480, 1180, 1440, 1600]:
        d.line([(x, 0), vp], fill=(8, 10, 12), width=4)
        d.line([(x, H), (vp[0] - 140, vp[1] + 220)], fill=(8, 10, 12), width=4)
    # wall panelling detail
    for i, x in enumerate([260, 620, 1300]):
        d.rectangle([x, 260, x + 150, 620], outline=(9, 11, 13), width=3)

    # doorway, ajar, red light bleeding out of the gap
    d.rectangle([880, 210, 1180, 760], fill=(6, 7, 8), outline=(3, 3, 4), width=6)
    d.polygon([(880, 210), (1100, 240), (1100, 760), (880, 760)], fill=(11, 11, 12))
    d.rectangle([1100, 236, 1116, 758], fill=(190, 26, 34))
    d.rectangle([860, 752, 1200, 776], fill=(120, 18, 24))

    def red(dr, _i, _c):
        dr.rectangle([1096, 230, 1122, 760], fill=(235, 40, 44, 255))
        dr.polygon([(1060, 760), (1200, 760), (1420, 900), (930, 900)], fill=(150, 24, 30, 255))
        dr.ellipse([980, 600, 1240, 830], fill=(190, 34, 38, 255))

    img = add_glow(img, red, blur=95, intensity=0.75, color=(225, 40, 44, 255))

    # wet floor reflection
    def reflection(dr, _i, _c):
        dr.polygon([(1080, 780), (1140, 780), (1210, 900), (990, 900)], fill=(120, 24, 28, 255))

    img = add_glow(img, reflection, blur=55, intensity=0.4, color=(150, 30, 34, 255))

    # ceiling lamp, half dead
    def lamp(dr, _i):
        dr.line([(690, 0), (690, 120)], fill=(6, 6, 7), width=3)
        dr.polygon([(650, 120), (730, 120), (750, 160), (630, 160)], fill=(28, 24, 19))

    img = soft_shape(img, lamp, blur=1.0)

    def lamp_glow(dr, _i, _c):
        dr.ellipse([560, 130, 830, 400], fill=(255, 196, 128, 255))

    img = add_glow(img, lamp_glow, blur=110, intensity=0.4, color=(255, 196, 128, 255))

    # rain window on the right wall
    img = rain_window(img, (1300, 250, 1520, 520), seed=91, glass=(16, 30, 38), lit=0.45)

    # someone standing in the gap, only the suggestion of a shape
    def figure(dr, _i):
        dr.ellipse([1082, 380, 1116, 418], fill=(2, 2, 3))
        dr.polygon([(1070, 418), (1128, 418), (1140, 752), (1058, 752)], fill=(2, 2, 3))

    img = soft_shape(img, figure, blur=7)
    return finish(img, seed=92, vig=0.95, grain=4.0, exposure=1.45)


def landing():
    """Fourth-floor landing: 4A left, 4B right, lift and stairwell beyond."""
    img = hue_gradient([(0.0, (6, 8, 10)), (0.55, (13, 16, 18)), (0.72, (10, 12, 14)), (1.0, (4, 5, 6))])
    d = ImageDraw.Draw(img)
    # ceiling and floor perspective lines
    d.line([(0, 250), (W, 250)], fill=(4, 5, 6), width=5)
    d.line([(0, 690), (W, 690)], fill=(4, 5, 6), width=4)
    for x in range(-300, W + 300, 160):
        d.line([(W // 2, 690), (x, 900)], fill=(5, 6, 7), width=2)
    # skirting
    d.line([(0, 660), (W, 660)], fill=(30, 26, 23), width=3)

    # door 4A (left) and 4B (right), both slightly ajar in the dark
    def door_4a(dr, _i):
        dr.rectangle([90, 250, 330, 690], fill=(16, 14, 13, 255))
        dr.rectangle([90, 250, 330, 690], outline=(40, 33, 28, 255), width=8)
        dr.rectangle([106, 266, 314, 674], fill=(24, 21, 19, 255))
        dr.rectangle([106, 266, 314, 674], outline=(11, 9, 8, 255), width=3)
        dr.ellipse([290, 470, 306, 486], fill=(92, 78, 58, 255))
        # number plate
        dr.rectangle([180, 292, 238, 322], fill=(12, 11, 10, 255), outline=(70, 60, 48, 255), width=2)

    img = soft_shape(img, door_4a, blur=0.9)

    def door_4b(dr, _i):
        dr.rectangle([1160, 240, 1400, 690], fill=(14, 12, 11, 255))
        dr.rectangle([1160, 240, 1400, 690], outline=(38, 31, 26, 255), width=8)
        dr.rectangle([1176, 256, 1384, 674], fill=(22, 19, 17, 255))
        # ajar strip of cold light
        dr.polygon([(1176, 256), (1236, 256), (1206, 674), (1176, 674)], fill=(22, 32, 36, 255))
        dr.ellipse([1360, 470, 1376, 486], fill=(92, 78, 58, 255))
        dr.rectangle([1250, 282, 1308, 312], fill=(12, 11, 10, 255), outline=(70, 60, 48, 255), width=2)

    img = soft_shape(img, door_4b, blur=0.9)

    # lift, brushed steel with a seam of red
    def lift(dr, _i):
        dr.rectangle([1420, 270, 1580, 690], fill=(18, 21, 23, 255))
        dr.rectangle([1420, 270, 1580, 690], outline=(44, 48, 50, 255), width=5)
        dr.line([(1500, 276), (1500, 684)], fill=(8, 9, 10), width=4)
        dr.rectangle([1536, 420, 1560, 470], fill=(10, 11, 12, 255), outline=(80, 70, 58, 255), width=1)
        dr.ellipse([1544, 434, 1552, 442], fill=(150, 44, 44, 255))
        dr.rectangle([1428, 300, 1492, 360], fill=(10, 13, 15, 255))

    img = soft_shape(img, lift, blur=1.0)

    # stairwell opening, a black rectangle with a handrail
    def stairs(dr, _i):
        dr.rectangle([392, 336, 648, 690], fill=(3, 4, 5, 255))
        dr.rectangle([392, 336, 648, 690], outline=(30, 27, 24, 255), width=6)
        dr.line([(404, 662), (636, 600)], fill=(58, 52, 44, 255), width=5)
        dr.line([(404, 610), (636, 548)], fill=(38, 34, 30, 255), width=3)
        for i in range(6):
            dr.line([(420 + i * 36, 662 - i * 10), (420 + i * 36, 690)], fill=(8, 9, 10), width=3)

    img = soft_shape(img, stairs, blur=1.2)

    # notice board with floor plan
    def board(dr, _i):
        dr.rectangle([690, 300, 880, 470], fill=(36, 31, 26, 255))
        dr.rectangle([690, 300, 880, 470], outline=(64, 54, 42, 255), width=4)
        dr.rectangle([708, 318, 862, 452], fill=(92, 84, 70, 255))
        for i in range(4):
            dr.line([(714, 340 + i * 26), (856, 340 + i * 26)], fill=(48, 44, 38), width=1)
        dr.line([(760, 330), (760, 444)], fill=(48, 44, 38), width=2)
        dr.line([(714, 400), (856, 400)], fill=(48, 44, 38), width=2)

    img = soft_shape(img, board, blur=0.7)

    # damp patch shaped like a door
    def damp(dr, _i):
        dr.ellipse([520, 700, 700, 780], fill=(8, 11, 12, 255))
        dr.rectangle([560, 706, 660, 776], fill=(7, 9, 10, 255))

    img = soft_shape(img, damp, blur=18)

    def ceiling_glow(dr, _i, _c):
        dr.ellipse([720, 232, 900, 268], fill=(170, 200, 195, 255))

    img = add_glow(img, ceiling_glow, blur=80, intensity=0.28, color=(170, 200, 195, 255))
    return finish(img, seed=101, vig=0.92, grain=4.0)


def stairwell():
    img = hue_gradient([(0.0, (5, 7, 9)), (0.45, (11, 14, 16)), (0.7, (9, 11, 13)), (1.0, (3, 4, 5))])
    d = ImageDraw.Draw(img)
    # shaft walls converge toward a distant landing
    d.polygon([(0, 0), (470, 220), (470, 700), (0, 900)], fill=(8, 10, 12))
    d.polygon([(1600, 0), (1130, 220), (1130, 700), (1600, 900)], fill=(7, 9, 11))
    d.rectangle([470, 220, 1130, 700], fill=(14, 16, 17))

    # far landing and a door with a number
    def far_door(dr, _i):
        dr.rectangle([690, 300, 910, 640], fill=(6, 7, 8, 255))
        dr.rectangle([690, 300, 910, 640], outline=(34, 30, 26, 255), width=5)
        dr.rectangle([756, 318, 844, 352], fill=(46, 40, 32, 255))

    img = soft_shape(img, far_door, blur=1.6)

    # stairs descending left to right, railings
    def steps(dr, _i):
        for i in range(12):
            y = 640 + i * 20
            dr.polygon([(140 + i * 42, y), (520 + i * 52, y + 8), (520 + i * 52, y + 34), (140 + i * 42, y + 26)],
                       fill=(23, 24, 24, 255))
            dr.line([(140 + i * 42, y), (520 + i * 52, y + 8)], fill=(52, 50, 46, 255), width=2)
        dr.line([(120, 520), (700, 900)], fill=(68, 60, 48, 255), width=6)
        dr.line([(180, 480), (760, 860)], fill=(42, 38, 32, 255), width=3)
        for i in range(10):
            dr.line([(150 + i * 58, 520 + i * 38), (150 + i * 58, 620 + i * 38)], fill=(54, 48, 40, 255), width=3)

    img = soft_shape(img, steps, blur=1.0)

    # pipes and a caged bulb
    def pipes(dr, _i):
        dr.line([(1108, 120), (1108, 760)], fill=(30, 34, 34, 255), width=16)
        dr.line([(1108, 120), (1320, 120)], fill=(30, 34, 34, 255), width=12)
        dr.line([(1120, 300), (1120, 300)], fill=(40, 44, 44, 255), width=4)
        dr.line([(980, 90), (980, 560)], fill=(24, 28, 28, 255), width=9)
        dr.rectangle([1060, 200, 1090, 230], fill=(10, 11, 12, 255))

    img = soft_shape(img, pipes, blur=1.1)

    def bulb(dr, _i, _c):
        dr.ellipse([742, 120, 786, 170], fill=(180, 200, 185, 255))

    img = add_glow(img, bulb, blur=90, intensity=0.30, color=(180, 200, 185, 255))

    img = rain_window(img, (760, 96, 1010, 260), seed=111, glass=(14, 26, 32), lit=0.35)
    return finish(img, seed=112, vig=0.95, grain=4.2)


def neighbor():
    img = hue_gradient([(0.0, (7, 8, 10)), (0.5, (13, 14, 16)), (1.0, (4, 5, 6))])
    d = ImageDraw.Draw(img)
    d.line([(0, 660), (W, 660)], fill=(4, 5, 6), width=4)
    d.line([(0, 560), (W, 560)], fill=(16, 14, 12), width=2)

    # television, static-lit
    def tv(dr, _i):
        dr.rounded_rectangle([90, 360, 470, 640], radius=12, fill=(9, 10, 11, 255))
        dr.rounded_rectangle([112, 382, 448, 606], radius=6, fill=(42, 52, 54, 255))
        dr.rectangle([90, 640, 470, 660], fill=(6, 6, 7, 255))
        dr.line([(210, 660), (190, 730)], fill=(7, 7, 8), width=8)
        dr.line([(340, 660), (360, 730)], fill=(7, 7, 8), width=8)

    img = soft_shape(img, tv, blur=1.0)

    def tv_glow(dr, _i, _c):
        dr.rectangle([124, 394, 436, 596], fill=(160, 185, 185, 255))

    img = add_glow(img, tv_glow, blur=80, intensity=0.30, color=(170, 195, 195, 255))

    # sofa under a wall of photographs
    def sofa(dr, _i):
        dr.rounded_rectangle([640, 500, 1120, 740], radius=22, fill=(26, 23, 21, 255))
        dr.rounded_rectangle([660, 460, 1100, 560], radius=20, fill=(32, 28, 25, 255))
        dr.rounded_rectangle([680, 520, 820, 600], radius=16, fill=(38, 33, 28, 255))
        dr.rounded_rectangle([940, 520, 1080, 600], radius=16, fill=(34, 30, 26, 255))
        dr.line([(640, 720), (640, 760)], fill=(12, 11, 10), width=8)
        dr.line([(1120, 720), (1120, 760)], fill=(12, 11, 10), width=8)

    img = soft_shape(img, sofa, blur=1.2)

    img = frame_on_wall(img, (690, 210, 810, 330), (30, 30, 30), tilt=True)
    img = frame_on_wall(img, (850, 220, 950, 320), (36, 34, 32))
    img = frame_on_wall(img, (990, 200, 1130, 330), (26, 27, 29), tilt=True)

    # side table with a cassette deck
    def table(dr, _i):
        dr.rectangle([1200, 540, 1450, 700], fill=(36, 28, 22, 255))
        dr.rectangle([1200, 540, 1450, 556], fill=(58, 46, 34, 255))
        dr.line([(1230, 700), (1220, 780)], fill=(16, 12, 10), width=8)
        dr.line([(1420, 700), (1430, 780)], fill=(16, 12, 10), width=8)
        dr.rounded_rectangle([1270, 486, 1400, 540], radius=4, fill=(18, 18, 19, 255))
        dr.rectangle([1290, 498, 1340, 520], fill=(60, 58, 52, 255))

    img = soft_shape(img, table, blur=1.0)

    # window with fire escape
    img = rain_window(img, (1210, 120, 1490, 420), seed=121, glass=(18, 30, 34), lit=0.32)

    def bars(dr, _i):
        for i in range(6):
            dr.line([(1220 + i * 50, 130), (1220 + i * 50, 410)], fill=(8, 9, 10), width=3)
        dr.line([(1210, 260), (1490, 260)], fill=(8, 9, 10), width=3)

    img = soft_shape(img, bars, blur=0.6)
    return finish(img, seed=122, vig=0.90, grain=4.0)


def lift():
    img = hue_gradient([(0.0, (9, 11, 12)), (0.55, (17, 19, 20)), (1.0, (6, 7, 8))])
    d = ImageDraw.Draw(img)
    # brushed metal panels
    for x in range(0, W, 200):
        d.line([(x, 0), (x, 900)], fill=(8, 9, 10), width=3)
    d.line([(0, 760), (W, 760)], fill=(5, 6, 7), width=6)
    d.line([(0, 120), (W, 120)], fill=(8, 9, 10), width=6)

    # mirror wall, dull and slightly wrong
    def mirror(dr, _i):
        dr.rectangle([980, 180, 1440, 720], fill=(15, 20, 22, 255))
        dr.rectangle([980, 180, 1440, 720], outline=(52, 58, 58, 255), width=6)
        dr.rectangle([1000, 200, 1420, 700], fill=(18, 24, 26, 255))
        # reflection smeared
        dr.ellipse([1150, 360, 1230, 440], fill=(30, 38, 40, 255))
        dr.polygon([(1120, 440), (1270, 440), (1300, 700), (1090, 700)], fill=(22, 28, 30, 255))

    img = soft_shape(img, mirror, blur=3)

    # button panel
    def panel(dr, _i):
        dr.rectangle([210, 330, 330, 620], fill=(12, 14, 15, 255))
        dr.rectangle([210, 330, 330, 620], outline=(60, 64, 62, 255), width=3)
        for row in range(4):
            for col in range(2):
                cx = 246 + col * 50
                cy = 370 + row * 58
                dr.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], fill=(30, 32, 31, 255), outline=(80, 80, 74), width=1)
                dr.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(120, 40, 40, 255))
        dr.rectangle([232, 590, 308, 606], fill=(58, 50, 40, 255))

    img = soft_shape(img, panel, blur=0.8)

    def ceiling(dr, _i, _c):
        dr.rectangle([600, 80, 1000, 116], fill=(190, 205, 195, 255))

    img = add_glow(img, ceiling, blur=90, intensity=0.24, color=(190, 205, 195, 255))
    return finish(img, seed=131, vig=0.86, grain=3.8)


def basement():
    img = hue_gradient([(0.0, (4, 5, 6)), (0.5, (9, 10, 11)), (1.0, (2, 3, 3))])
    d = ImageDraw.Draw(img)
    d.line([(0, 700), (W, 700)], fill=(3, 4, 4), width=5)
    # rough blockwork
    for y in range(100, 700, 90):
        d.line([(0, y), (W, y)], fill=(7, 8, 8), width=2)
    for x in range(0, W, 180):
        d.line([(x, 100), (x, 700)], fill=(7, 8, 8), width=2)

    # boiler, a fat cylinder with a pilot light
    def boiler(dr, _i):
        dr.rounded_rectangle([120, 250, 520, 720], radius=40, fill=(20, 22, 21, 255))
        dr.rounded_rectangle([120, 250, 520, 720], radius=40, outline=(44, 46, 42, 255), width=5)
        dr.rectangle([150, 380, 490, 400], fill=(10, 11, 10, 255))
        dr.ellipse([280, 470, 340, 530], fill=(12, 12, 11, 255), outline=(70, 66, 58, 255), width=3)
        dr.ellipse([302, 492, 318, 508], fill=(176, 86, 48, 255))
        dr.line([(320, 250), (320, 110)], fill=(30, 30, 28, 255), width=18)
        dr.line([(320, 110), (720, 110)], fill=(30, 30, 28, 255), width=14)

    img = soft_shape(img, boiler, blur=1.2)

    # fuse box with switches
    def fuse(dr, _i):
        dr.rectangle([820, 250, 1010, 470], fill=(18, 19, 17, 255))
        dr.rectangle([820, 250, 1010, 470], outline=(56, 54, 46, 255), width=4)
        for row in range(3):
            for col in range(3):
                dr.rectangle([840 + col * 54, 272 + row * 58, 878 + col * 54, 316 + row * 58], fill=(8, 9, 8, 255))
                dr.rectangle([850 + col * 54, 280 + row * 58, 868 + col * 54, 300 + row * 58], fill=(62, 58, 50, 255))

    img = soft_shape(img, fuse, blur=0.9)

    # table and ledger
    def ledger(dr, _i):
        dr.rectangle([1060, 520, 1420, 570], fill=(42, 32, 22, 255))
        dr.line([(1080, 570), (1070, 720)], fill=(20, 15, 11), width=9)
        dr.line([(1400, 570), (1410, 720)], fill=(20, 15, 11), width=9)
        dr.polygon([(1130, 486), (1330, 486), (1342, 522), (1118, 522)], fill=(92, 84, 68, 255))
        dr.line([(1230, 488), (1230, 520)], fill=(56, 50, 42), width=2)

    img = soft_shape(img, ledger, blur=0.8)

    # heavy basement door
    def door(dr, _i):
        dr.rectangle([1440, 240, 1590, 700], fill=(10, 11, 11, 255))
        dr.rectangle([1440, 240, 1590, 700], outline=(36, 40, 38, 255), width=5)
        dr.rectangle([1452, 252, 1578, 688], fill=(14, 15, 15, 255))
        dr.ellipse([1556, 450, 1572, 470], fill=(90, 80, 62, 255))
        dr.line([(1448, 300), (1588, 300)], fill=(30, 33, 31), width=3)

    img = soft_shape(img, door, blur=1.0)

    def bulb(dr, _i, _c):
        dr.ellipse([690, 110, 726, 150], fill=(190, 190, 160, 255))

    img = add_glow(img, bulb, blur=70, intensity=0.32, color=(190, 190, 160, 255))

    # pipes along the ceiling
    def pipes(dr, _i):
        dr.line([(0, 160), (900, 160)], fill=(24, 26, 24, 255), width=9)
        dr.line([(0, 190), (700, 190)], fill=(20, 22, 20, 255), width=6)
        for x in range(120, 900, 140):
            dr.line([(x, 150), (x, 174)], fill=(40, 42, 38, 255), width=4)

    img = soft_shape(img, pipes, blur=0.8)
    return finish(img, seed=141, vig=1.0, grain=4.6, exposure=1.6)


# ---------------------------------------------------------------------------
# Photographs, icons, cursor, UI
# ---------------------------------------------------------------------------

def polaroid(name, scene_fn, caption_dark=True):
    pw, ph = 440, 520
    card = Image.new("RGB", (pw, ph), (208, 202, 188))
    card = finish(card, seed=5, vig=0.25, grain=4.0, aberration=0)
    photo = scene_fn(360, 360)
    card.paste(photo, (40, 40))
    arr = np.asarray(card).astype(np.float32)
    yy = np.linspace(0, 1, ph)[:, None, None]
    arr *= 1.0 - 0.18 * (1 - yy)
    card = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    card = card.filter(ImageFilter.GaussianBlur(0.4))
    card = card.rotate(random.Random(name).uniform(-3.0, 3.0), resample=Image.BICUBIC,
                       expand=True, fillcolor=(0, 0, 0))
    out = os.path.join(ROOT, "assets", "textures", "photos", name)
    card.save(out)


def photo_scene_wrong_door(w=360, h=360):
    img = gradient((10, 13, 16), (4, 5, 6), w, h)
    d = ImageDraw.Draw(img)
    d.rectangle([110, 60, 250, 300], fill=(5, 5, 6), outline=(2, 2, 2), width=4)
    d.rectangle([122, 70, 238, 288], outline=(28, 26, 24), width=2)
    d.ellipse([196, 168, 204, 176], fill=(74, 64, 50))
    d.rectangle([110, 292, 250, 304], fill=(80, 20, 24))
    # legs under the door
    d.rectangle([150, 300, 166, 340], fill=(3, 3, 4))
    d.rectangle([194, 300, 210, 340], fill=(3, 3, 4))
    arr = np.asarray(img).astype(np.float32)
    arr += np.random.default_rng(18).normal(0, 12, (h, w, 1))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def photo_scene_many_doors(w=360, h=360):
    img = gradient((9, 12, 14), (3, 4, 5), w, h)
    d = ImageDraw.Draw(img)
    rng = random.Random(33)
    for i in range(14):
        x = rng.randint(0, w - 40)
        y = rng.randint(20, h - 90)
        dw = rng.randint(26, 52)
        dh = rng.randint(60, 120)
        d.rectangle([x, y, x + dw, y + dh], fill=(4, 4, 5), outline=(24, 22, 20), width=1)
        d.ellipse([x + dw - 8, y + dh // 2, x + dw - 4, y + dh // 2 + 4], fill=(70, 60, 48))
    arr = np.asarray(img).astype(np.float32)
    arr += np.random.default_rng(19).normal(0, 14, (h, w, 1))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def photo_scene_sleeping(w=360, h=360):
    img = gradient((12, 13, 15), (4, 4, 5), w, h)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 220, w, h], fill=(9, 9, 10))
    d.rounded_rectangle([40, 150, 320, 300], radius=30, fill=(34, 33, 34))
    d.ellipse([70, 160, 150, 230], fill=(58, 54, 50))  # pillow
    d.ellipse([150, 172, 196, 222], fill=(22, 20, 20))  # head
    d.ellipse([240, 40, 250, 50], fill=(150, 140, 120))  # a light far above
    arr = np.asarray(img).astype(np.float32)
    rng = np.random.default_rng(20)
    arr += rng.normal(0, 13, (h, w, 1))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))


def make_noise_tile():
    rng = np.random.default_rng(404)
    a = rng.integers(0, 255, (512, 512), dtype=np.uint8)
    Image.fromarray(a, mode="L").save(os.path.join(ROOT, "assets", "textures", "ui", "noise.png"))


def make_cursor():
    for name, accent, scale in [("cursor.png", (168, 40, 46), 1.0), ("cursor_hover.png", (214, 66, 66), 1.12)]:
        size = 48
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        c = size // 2
        r = int(11 * scale)
        d.ellipse([c - r, c - r, c + r, c + r], outline=(228, 222, 210, 235), width=2)
        d.ellipse([c - 3, c - 3, c + 3, c + 3], fill=(*accent, 255))
        for ang in (0, 90, 180, 270):
            a = math.radians(ang)
            d.line([(c + math.cos(a) * (r + 2), c + math.sin(a) * (r + 2)),
                    (c + math.cos(a) * (r + 7), c + math.sin(a) * (r + 7))],
                   fill=(228, 222, 210, 190), width=2)
        img.save(os.path.join(ROOT, "assets", "textures", "ui", name))


def item_icon(name, draw_fn):
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_fn(d)
    img.save(os.path.join(ROOT, "assets", "textures", "items", name))


def make_items():
    bone = (198, 188, 168, 255)
    dim = (120, 112, 100, 255)
    red = (168, 42, 46, 255)

    def phone(d):
        d.rounded_rectangle([42, 20, 86, 108], radius=9, outline=bone, width=3)
        d.rectangle([48, 30, 80, 92], fill=(20, 24, 26, 255), outline=dim, width=1)
        d.ellipse([60, 96, 68, 104], fill=dim)
        d.line([(52, 36), (76, 36)], fill=red, width=2)

    def key(d):
        d.ellipse([30, 34, 66, 70], outline=bone, width=4)
        d.line([(64, 52), (104, 52)], fill=bone, width=5)
        d.line([(94, 52), (94, 66)], fill=bone, width=5)
        d.line([(104, 52), (104, 62)], fill=bone, width=5)

    def polaroid_icon(d):
        d.rectangle([30, 20, 98, 104], fill=(206, 200, 184, 255))
        d.rectangle([38, 28, 90, 82], fill=(38, 44, 48, 255))
        d.rectangle([38, 86, 90, 90], fill=(90, 86, 78, 255))

    def pills(d):
        d.rounded_rectangle([34, 46, 94, 82], radius=10, fill=(200, 190, 168, 255))
        d.line([(64, 46), (64, 82)], fill=(90, 84, 74), width=3)

    def note(d):
        d.polygon([(34, 22), (96, 22), (96, 96), (52, 110), (34, 96)], fill=(198, 192, 176, 255))
        for y in (40, 54, 68):
            d.line([(44, y), (86, y)], fill=(60, 58, 54), width=3)
        d.line([(44, 84), (70, 84)], fill=red, width=3)

    def crowbar(d):
        d.line([(36, 100), (86, 42)], fill=(150, 132, 100, 255), width=8)
        d.arc([74, 20, 106, 62], 160, 350, fill=(150, 132, 100, 255), width=7)

    def candle(d):
        d.rectangle([52, 50, 82, 106], fill=(196, 186, 166, 255))
        d.line([(67, 50), (67, 30)], fill=(60, 56, 50), width=2)
        d.ellipse([63, 22, 71, 34], fill=(220, 120, 60, 255))

    def photo(d):
        d.rectangle([30, 30, 98, 98], fill=(206, 200, 184, 255))
        d.rectangle([38, 38, 90, 90], fill=(30, 36, 40, 255))
        d.ellipse([58, 52, 70, 64], fill=(150, 142, 126, 255))
        d.polygon([(48, 90), (80, 90), (64, 66)], fill=(150, 142, 126, 255))

    def cassette(d):
        d.rounded_rectangle([22, 38, 106, 94], radius=5, fill=(48, 44, 40, 255), outline=bone, width=2)
        d.rectangle([34, 50, 94, 70], fill=(206, 198, 180, 255))
        d.ellipse([44, 54, 60, 70], fill=(30, 28, 26, 255))
        d.ellipse([68, 54, 84, 70], fill=(30, 28, 26, 255))
        d.line([(40, 80), (88, 80)], fill=red, width=2)
        d.line([(40, 86), (72, 86)], fill=dim, width=2)

    def floor_plan(d):
        d.polygon([(28, 20), (100, 20), (100, 100), (28, 108)], fill=(188, 182, 166, 255))
        d.line([(28, 20), (100, 20), (100, 100), (28, 108), (28, 20)], fill=(70, 66, 58), width=2)
        d.line([(64, 20), (64, 66)], fill=(70, 66, 58), width=2)
        d.line([(28, 66), (64, 66)], fill=(70, 66, 58), width=2)
        d.line([(64, 80), (100, 80)], fill=(70, 66, 58), width=2)
        d.line([(78, 80), (78, 100)], fill=(70, 66, 58), width=2)
        d.ellipse([72, 88, 84, 96], fill=red)

    for nm, fn in [("phone.png", phone), ("key.png", key), ("polaroid.png", polaroid_icon),
                   ("pills.png", pills), ("note.png", note), ("crowbar.png", crowbar),
                   ("candle.png", candle), ("photograph.png", photo),
                   ("cassette.png", cassette), ("floor_plan.png", floor_plan)]:
        item_icon(nm, fn)


def make_boot():
    img = Image.new("RGB", (W, H), (4, 4, 5))
    d = ImageDraw.Draw(img)
    d.text((60, 60), "", fill=(200, 200, 200))
    arr = np.asarray(img).astype(np.float32)
    arr += np.random.default_rng(9).normal(0, 3, (H, W, 1))
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(
        os.path.join(ROOT, "assets", "textures", "ui", "boot.png"))


def main():
    os.makedirs(os.path.join(ROOT, "assets", "textures", "rooms"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "assets", "textures", "photos"), exist_ok=True)
    rooms = {
        "bedroom": bedroom,
        "living_room": living_room,
        "kitchen": kitchen,
        "bathroom": bathroom,
        "corridor": corridor,
        "front_door": front_door,
        "landing": landing,
        "stairwell": stairwell,
        "neighbor": neighbor,
        "lift": lift,
        "basement_landing": basement,
        "title": title_bg,
    }
    for name, fn in rooms.items():
        out = os.path.join(ROOT, "assets", "textures", "rooms", name + ".png")
        fn().save(out, optimize=True)
        print("room", name, os.path.getsize(out) // 1024, "KB")

    polaroid("photo_door.png", photo_scene_wrong_door)
    polaroid("photo_doors.png", photo_scene_many_doors)
    polaroid("photo_sleep.png", photo_scene_sleeping)
    make_noise_tile()
    make_cursor()
    make_items()
    make_boot()
    print("art generation complete")


if __name__ == "__main__":
    main()
