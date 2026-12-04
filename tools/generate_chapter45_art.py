#!/usr/bin/env python3
"""Chapter 4-5 layered environments and CCTV stills.

Five rooms, each split into back / mid / foreground plates so RoomView can
parallax them. The flattened plate becomes the CCTV still. All geometry is
drawn here; no external imagery is used.

Usage: python3 tools/generate_chapter45_art.py
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_art as art  # noqa: E402

W, H = art.W, art.H
ROOT = art.ROOT
ROOM_DIR = os.path.join(ROOT, "assets", "textures", "rooms")
CCTV_DIR = os.path.join(ROOT, "assets", "textures", "cctv")


def rgba():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def shell(top, mid, floor, floor_y=0.68, seed=1):
    bg = art.gradient(top, mid).convert("RGB")
    d = ImageDraw.Draw(bg)
    y = int(H * floor_y)
    d.rectangle([0, y, W, H], fill=floor)
    for i in range(-8, 24):
        x = int(W * 0.5 + (i - 8) * 150)
        d.line([(int(W * 0.5), y), (x, H)], fill=tuple(min(255, c + 7) for c in floor), width=2)
    for j in range(1, 8):
        yy = y + int((H - y) * (j / 7.0) ** 1.7)
        d.line([(0, yy), (W, yy)], fill=tuple(min(255, c + 5) for c in floor), width=2)
    d.rectangle([0, y - 12, W, y], fill=(10, 11, 12))
    return art.finish(bg, seed=seed, vig=0.78, grain=3.2, aberration=1, exposure=1.1, gamma=0.96)


def glow(base, draw_fn, blur=80, intensity=0.5, color=(255, 210, 160, 255)):
    return art.add_glow(base, draw_fn, blur=blur, intensity=intensity, color=color)


def ceiling_tube(bg, x, y, width, color=(205, 198, 178)):
    def light(d, _img, _c):
        d.rounded_rectangle([x - width // 2, y - 10, x + width // 2, y + 10], radius=6, fill=(255, 222, 180, 170))
    bg = glow(bg, light, blur=90, intensity=0.5)
    d = ImageDraw.Draw(bg)
    d.rounded_rectangle([x - width // 2, y - 7, x + width // 2, y + 7], radius=4, fill=color)
    return bg


def door(d, x, y, w, h, color=(30, 28, 24), frame=(11, 11, 11), handle=(116, 100, 70)):
    d.rectangle([x - 12, y - 12, x + w + 12, y + h + 12], fill=frame)
    d.rectangle([x, y, x + w, y + h], fill=color)
    d.rectangle([x + 14, y + 16, x + w - 14, y + h - 16], outline=tuple(min(255, c + 9) for c in color), width=3)
    d.rectangle([x + w // 2 - 4, y + h * 0.1, x + w // 2 + 4, y + h * 0.52], fill=tuple(max(0, c - 5) for c in color))
    d.ellipse([x + w - 32, y + h * 0.52, x + w - 20, y + h * 0.52 + 12], fill=handle)


def frame(img, x, y, w, h, tone=(40, 36, 30)):
    d = ImageDraw.Draw(img)
    d.rectangle([x, y, x + w, y + h], fill=(16, 14, 12))
    d.rectangle([x + 4, y + 4, x + w - 4, y + h - 4], fill=tone)
    d.rectangle([x + 12, y + 12, x + w - 12, y + h - 12], fill=(28, 26, 23))


def shelf_row(d, x, y, w, h, rows=5, tone=(38, 32, 25)):
    d.rectangle([x, y, x + w, y + h], fill=(14, 13, 12))
    for r in range(rows):
        yy = y + int(h * (r + 1) / rows)
        d.rectangle([x, yy - 5, x + w, yy], fill=tone)
        bx = x + 10
        b = 0
        while bx < x + w - 14 and b < 13:
            bw = 10 + (b * 7) % 16
            bh = int(h / rows * (0.42 + ((b * 11) % 20) / 100.0))
            tint = (44 + b * 2, 38 + b, 29)
            d.rectangle([bx, yy - 8 - bh, min(bx + bw, x + w - 8), yy - 8], fill=tint)
            if b % 4 == 1:
                d.rectangle([bx + 2, yy - 9 - bh, min(bx + bw, x + w - 8) - 2, yy - 9 - bh + 5], fill=(92, 74, 48))
            bx += bw + 3
            b += 1


def write(name, back, mid, fore):
    os.makedirs(ROOM_DIR, exist_ok=True)
    for suffix, img in (("_back", back), ("_mid", mid), ("_fore", fore)):
        # Response: keep alpha in the overlay plates; flattening them to RGB
        # paints the whole foreground black and hides the room in game.
        img.save(os.path.join(ROOM_DIR, name + suffix + ".png"), optimize=True)
    flat = back.convert("RGBA")
    flat.alpha_composite(mid.convert("RGBA"))
    flat.alpha_composite(fore.convert("RGBA"))
    return flat.convert("RGB")


def cctv(flat, name, tint=(118, 138, 112), seed=1):
    os.makedirs(CCTV_DIR, exist_ok=True)
    img = flat.convert("RGB").resize((960, 540), Image.LANCZOS)
    arr = __import__("numpy").asarray(img).astype("float32")
    arr = arr * 0.72 + 18.0
    arr[:, :, 0] *= 0.92
    arr[:, :, 2] *= 0.95
    noise = __import__("numpy").random.default_rng(seed).normal(0, 7.5, arr.shape)
    arr = __import__("numpy").clip(arr + noise, 0, 255).astype("uint8")
    out = Image.fromarray(arr)
    d = ImageDraw.Draw(out)
    for y in range(0, 540, 3):
        d.line([(0, y), (960, y)], fill=(0, 0, 0, 22), width=1)
    out = out.filter(ImageFilter.GaussianBlur(0.4))
    out.save(os.path.join(CCTV_DIR, name + ".png"), optimize=True)


# ---------------------------------------------------------------------------
# Archive
# ---------------------------------------------------------------------------

def archive():
    back = shell((7, 10, 12), (20, 22, 21), (27, 23, 18), 0.66, seed=501)
    back = ceiling_tube(back, 320, 88, 240, (198, 190, 168))
    back = ceiling_tube(back, 1180, 88, 240, (198, 190, 168))
    d = ImageDraw.Draw(back)
    # far wall panelling
    for x in range(0, W, 200):
        d.line([(x, 110), (x, int(H * 0.66))], fill=(22, 24, 23), width=3)
    d.rectangle([0, 0, W, 26], fill=(8, 9, 9))

    mid = rgba()
    d = ImageDraw.Draw(mid)
    shelf_row(d, 40, 300, 420, 300, 5)
    shelf_row(d, 520, 300, 380, 300, 4)
    # desk
    d.rectangle([560, 610, 860, 640], fill=(40, 31, 22))
    d.rectangle([575, 640, 600, 760], fill=(24, 20, 16))
    d.rectangle([820, 640, 845, 760], fill=(24, 20, 16))
    # open ledger and lamp pool
    d.rectangle([650, 590, 760, 614], fill=(146, 134, 104))
    mid = glow(mid, lambda dr, _i, _c: dr.ellipse([620, 540, 800, 650], fill=(255, 208, 140, 90)), blur=70, intensity=0.8)
    # framed photographs
    frame(mid, 900, 290, 210, 210, (40, 36, 30))
    frame(mid, 1140, 330, 180, 170, (38, 33, 27))

    fore = rgba()
    d = ImageDraw.Draw(fore)
    door(d, 1330, 330, 190, 390, (26, 23, 19))
    # foreground shelf edge
    d.rectangle([0, 0, 70, H], fill=(9, 10, 10))
    d.rectangle([70, 0, 82, H], fill=(34, 28, 21))
    # hanging bulb cord
    d.line([(1050, 0), (1060, 210)], fill=(20, 20, 19), width=3)
    d.ellipse([1042, 210, 1078, 246], fill=(210, 196, 160))
    return back, mid, fore


# ---------------------------------------------------------------------------
# Laundry
# ---------------------------------------------------------------------------

def laundry():
    back = shell((8, 13, 14), (17, 24, 24), (30, 32, 31), 0.7, seed=511)
    back = ceiling_tube(back, 800, 80, 300, (192, 194, 178))
    d = ImageDraw.Draw(back)
    # tiled wall
    for x in range(0, W, 110):
        d.line([(x, 120), (x, int(H * 0.7))], fill=(21, 28, 28), width=2)
    for y in range(120, int(H * 0.7), 90):
        d.line([(0, y), (W, y)], fill=(20, 26, 26), width=2)

    mid = rgba()
    d = ImageDraw.Draw(mid)
    # machines
    for x in (420, 700):
        d.rounded_rectangle([x, 330, x + 240, 620], radius=12, fill=(46, 52, 51))
        d.ellipse([x + 55, 390, x + 185, 520], fill=(14, 17, 17), outline=(96, 104, 100), width=4)
        d.ellipse([x + 95, 430, x + 145, 480], fill=(30, 38, 38))
        d.rectangle([x + 30, 560, x + 210, 590], fill=(30, 34, 33))
    # sink and mirror
    d.rectangle([90, 520, 360, 560], fill=(60, 66, 64))
    d.rectangle([90, 560, 130, 760], fill=(30, 34, 33))
    d.rectangle([320, 560, 360, 760], fill=(30, 34, 33))
    frame(mid, 100, 230, 250, 260, (88, 96, 94))
    # drain
    d.ellipse([520, 700, 600, 736], fill=(18, 20, 20))
    for i in range(4):
        d.line([(526, 708 + i * 7), (594, 708 + i * 7)], fill=(70, 74, 70), width=2)
    # linen basket
    d.polygon([(860, 640), (1060, 640), (1040, 760), (880, 760)], fill=(62, 54, 40))
    d.line([(870, 660), (1050, 660)], fill=(92, 82, 62), width=2)

    fore = rgba()
    d = ImageDraw.Draw(fore)
    door(d, 40, 340, 150, 380, (24, 22, 19))
    # hanging pipes
    for x in (1180, 1230, 1280):
        d.line([(x, 0), (x + 20, H)], fill=(32, 36, 35), width=16)
        d.line([(x + 4, 0), (x + 24, H)], fill=(64, 70, 66), width=2)
    d.rectangle([1500, 0, W, H], fill=(17, 18, 18))
    d.line([(1500, 0), (1500, H)], fill=(38, 37, 34), width=4)
    return back, mid, fore


# ---------------------------------------------------------------------------
# Flat 4B
# ---------------------------------------------------------------------------

def flat_4b():
    back = shell((16, 12, 10), (32, 24, 19), (42, 31, 22), 0.7, seed=521)
    back = ceiling_tube(back, 900, 96, 220, (214, 198, 166))
    d = ImageDraw.Draw(back)
    # warm wallpaper pattern
    for x in range(0, W, 90):
        d.line([(x, 100), (x, int(H * 0.7))], fill=(38, 29, 22), width=2)
    # window frame on back
    d.rectangle([1180, 170, 1470, 560], fill=(12, 15, 16))
    d.rectangle([1200, 190, 1450, 540], fill=(30, 42, 48))

    mid = rgba()
    d = ImageDraw.Draw(mid)
    # television
    d.rounded_rectangle([80, 300, 380, 540], radius=10, fill=(20, 20, 19))
    d.rectangle([100, 320, 360, 500], fill=(38, 48, 46))
    d.ellipse([250, 505, 290, 525], fill=(60, 58, 48))
    # armchair
    d.rounded_rectangle([470, 380, 760, 650], radius=24, fill=(54, 40, 30))
    d.rounded_rectangle([500, 340, 730, 460], radius=20, fill=(66, 49, 36))
    d.rectangle([470, 600, 520, 700], fill=(32, 24, 19))
    d.rectangle([710, 600, 760, 700], fill=(32, 24, 19))
    # draped cardigan
    d.polygon([(520, 360), (610, 380), (600, 470), (540, 460)], fill=(74, 70, 62))
    # side table and phone
    d.rectangle([880, 520, 1020, 545], fill=(48, 35, 24))
    d.rectangle([900, 545, 915, 700], fill=(30, 23, 17))
    d.rectangle([985, 545, 1000, 700], fill=(30, 23, 17))
    d.rounded_rectangle([930, 485, 985, 518], radius=6, fill=(24, 22, 20))
    # photographs
    frame(mid, 880, 200, 120, 150, (40, 36, 30))
    frame(mid, 1030, 210, 120, 150, (37, 33, 28))
    frame(mid, 82, 160, 110, 130, (40, 36, 30))

    fore = rgba()
    d = ImageDraw.Draw(fore)
    door(d, 1420, 340, 150, 400, (32, 24, 18))
    # curtain, gathered in folds beside the window
    d.polygon([(1090, 150), (1250, 150), (1270, 640), (1070, 640)], fill=(52, 44, 35))
    for i in range(7):
        fx = 1090 + i * 26
        d.line([(fx, 155), (fx - 8, 638)], fill=(38, 32, 26), width=5)
        d.line([(fx + 7, 155), (fx - 1, 638)], fill=(66, 56, 44), width=2)
    d.rectangle([1070, 140, 1272, 158], fill=(30, 26, 21))
    return back, mid, fore


# ---------------------------------------------------------------------------
# Fifth stair
# ---------------------------------------------------------------------------

def stair_5():
    back = shell((6, 8, 10), (15, 17, 18), (24, 23, 21), 0.72, seed=531)
    d = ImageDraw.Draw(back)
    # concrete stair silhouette on the back
    for i in range(5):
        y = 520 - i * 70
        d.rectangle([300 + i * 70, y, 900 + i * 30, y + 16], fill=(30, 30, 28))
        d.rectangle([300 + i * 70, y, 300 + i * 70 + 16, y + 70], fill=(24, 24, 22))

    mid = rgba()
    d = ImageDraw.Draw(mid)
    # sealed door with paper strip
    d.rectangle([70, 240, 330, 700], fill=(12, 11, 10))
    d.rectangle([90, 260, 310, 680], fill=(38, 30, 23))
    d.rectangle([100, 270, 300, 670], outline=(50, 40, 30), width=3)
    for i in range(5):
        d.line([(110, 300 + i * 70), (290, 310 + i * 70)], fill=(54, 44, 34), width=2)
    # paper seal across the frame
    d.rectangle([60, 430, 340, 470], fill=(168, 156, 126))
    d.line([(60, 450), (340, 450)], fill=(120, 108, 84), width=1)
    # housing notice
    frame(mid, 520, 250, 170, 170, (120, 112, 92))
    # lift
    d.rectangle([1200, 300, 1460, 720], fill=(20, 22, 22))
    d.rectangle([1220, 320, 1440, 700], fill=(34, 37, 37))
    d.line([(1330, 320), (1330, 700)], fill=(16, 18, 18), width=3)
    d.ellipse([1260, 360, 1300, 400], fill=(140, 124, 90))
    d.ellipse([1360, 360, 1400, 400], fill=(140, 124, 90))

    fore = rgba()
    d = ImageDraw.Draw(fore)
    # cage light, front and centre
    d.line([(800, 0), (800, 160)], fill=(20, 20, 19), width=4)
    d.arc([730, 160, 870, 260], 0, 180, fill=(96, 88, 70), width=6)
    d.ellipse([770, 205, 830, 265], fill=(212, 196, 158))
    # rail in the very front
    d.line([(0, 760), (W, 700)], fill=(36, 33, 28), width=14)
    d.line([(0, 770), (W, 710)], fill=(74, 66, 54), width=2)
    # stair edge bottom-left
    d.polygon([(0, 900), (420, 760), (520, 900)], fill=(12, 12, 11))
    return back, mid, fore


# ---------------------------------------------------------------------------
# 4A, before the seal
# ---------------------------------------------------------------------------

def room_4a_past():
    back = shell((24, 18, 13), (58, 43, 30), (72, 52, 34), 0.7, seed=541)
    back = ceiling_tube(back, 800, 90, 260, (226, 200, 156))
    d = ImageDraw.Draw(back)
    # 1970s wallpaper stripes
    for x in range(0, W, 120):
        d.line([(x, 100), (x, int(H * 0.7))], fill=(64, 47, 33), width=6)
    # sealed window, back
    d.rectangle([60, 180, 330, 540], fill=(16, 18, 19))
    d.rectangle([80, 200, 310, 520], fill=(44, 58, 66))
    d.line([(195, 200), (195, 520)], fill=(14, 16, 17), width=6)
    d.line([(80, 360), (310, 360)], fill=(14, 16, 17), width=6)
    # paper seal across glass
    d.rectangle([55, 350, 335, 378], fill=(170, 158, 128))

    mid = rgba()
    d = ImageDraw.Draw(mid)
    # dining table, two chairs
    d.rectangle([380, 560, 900, 600], fill=(66, 46, 30))
    d.rectangle([420, 600, 450, 780], fill=(42, 29, 19))
    d.rectangle([830, 600, 860, 780], fill=(42, 29, 19))
    d.rectangle([470, 430, 530, 570], fill=(50, 35, 23))
    d.rectangle([760, 430, 820, 570], fill=(50, 35, 23))
    # plates and cups
    d.ellipse([520, 540, 590, 570], fill=(190, 178, 150))
    d.ellipse([690, 540, 760, 570], fill=(190, 178, 150))
    d.ellipse([620, 520, 650, 550], fill=(206, 192, 162))
    d.ellipse([660, 520, 690, 550], fill=(206, 192, 162))
    # bed, right
    d.rectangle([980, 470, 1420, 640], fill=(74, 54, 38))
    d.rectangle([1000, 440, 1400, 500], fill=(112, 92, 66))
    d.rectangle([980, 640, 1020, 780], fill=(40, 28, 18))
    d.rectangle([1380, 640, 1420, 780], fill=(40, 28, 18))
    # suitcase
    d.rectangle([1080, 400, 1230, 470], fill=(58, 44, 32))
    d.line([(1080, 430), (1230, 430)], fill=(96, 76, 54), width=2)
    # photograph, single
    frame(mid, 880, 210, 130, 160, (120, 104, 80))
    # hall mirror
    frame(mid, 650, 150, 150, 230, (96, 104, 100))

    fore = rgba()
    d = ImageDraw.Draw(fore)
    door(d, 1380, 330, 160, 400, (40, 29, 19))
    # foreground chair back, left
    d.rectangle([0, 520, 120, 580], fill=(38, 26, 17))
    d.rectangle([20, 580, 45, 860], fill=(30, 20, 13))
    d.rectangle([80, 580, 105, 860], fill=(30, 20, 13))
    # hanging lamp shade
    d.polygon([(740, 150), (860, 150), (830, 210), (770, 210)], fill=(84, 66, 40))
    d.line([(800, 0), (800, 150)], fill=(24, 18, 12), width=4)
    return back, mid, fore


def main():
    jobs = [
        ("archive", archive, 601),
        ("laundry", laundry, 602),
        ("flat_4b", flat_4b, 603),
        ("stair_5", stair_5, 604),
        ("room_4a_past", room_4a_past, 605),
    ]
    for name, fn, seed in jobs:
        back, mid, fore = fn()
        flat = write(name, back, mid, fore)
        cctv(flat, name, seed=seed)
        print("built", name)


if __name__ == "__main__":
    main()
