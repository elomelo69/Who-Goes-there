#!/usr/bin/env python3
"""Night Shift layered environment and CCTV generator.

Builds the five caretaker rooms as separate background, midground and
foreground plates so RoomView can parallax them behind a fixed camera. The
flattened plate is also used for room previews and converted to a CCTV still.

Usage:  python3 tools/generate_caretaker_art.py
Requires: pillow, numpy
"""

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_art as art  # noqa: E402

W, H = art.W, art.H
ROOT = art.ROOT
ROOMS = ["lobby", "security_office", "night_landing", "plant_room", "sealed_4a"]


def rgba():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def room_shell(top, bottom, floor_color, floor_y=0.68, seed=1):
    bg = art.gradient(top, bottom).convert("RGB")
    d = ImageDraw.Draw(bg)
    y = int(H * floor_y)
    d.rectangle([0, y, W, H], fill=floor_color)
    # floor perspective
    for i in range(-8, 24):
        x = int(W * 0.5 + (i - 8) * 150)
        d.line([(int(W * 0.5), y), (x, H)], fill=(floor_color[0] + 7, floor_color[1] + 7, floor_color[2] + 6), width=2)
    for j in range(1, 8):
        yy = y + int((H - y) * (j / 7.0) ** 1.7)
        d.line([(0, yy), (W, yy)], fill=(floor_color[0] + 5, floor_color[1] + 5, floor_color[2] + 4), width=2)
    # skirting
    d.rectangle([0, y - 14, W, y], fill=(12, 13, 14))
    bg = art.finish(bg, seed=seed, vig=0.72, grain=3.0, aberration=1, exposure=1.2, gamma=0.95)
    return bg


def door(d, x, y, w, h, color=(34, 31, 27), frame=(12, 12, 12), handle=True):
    d.rectangle([x - 10, y - 10, x + w + 10, y + h + 10], fill=frame)
    d.rectangle([x, y, x + w, y + h], fill=color)
    d.rectangle([x + 14, y + 16, x + w - 14, y + h - 16], outline=(color[0] + 10, color[1] + 9, color[2] + 8), width=3)
    d.rectangle([x + w // 2 - 4, y + h * 0.12, x + w // 2 + 4, y + h * 0.56], fill=(color[0] + 6, color[1] + 5, color[2] + 4))
    if handle:
        d.ellipse([x + w - 34, y + h * 0.52, x + w - 22, y + h * 0.52 + 12], fill=(118, 102, 72))


def ceiling_light(bg, cx, cy, width, warm=(255, 214, 164)):
    def glow(d, img, color):
        d.rounded_rectangle([cx - width // 2, cy - 12, cx + width // 2, cy + 12], radius=8, fill=color[:3] + (230,))

    bg = art.add_glow(bg, glow, blur=95, intensity=0.55, color=warm + (255,))
    d = ImageDraw.Draw(bg)
    d.rounded_rectangle([cx - width // 2, cy - 9, cx + width // 2, cy + 9], radius=6, fill=(206, 200, 180))
    return bg


# ---------------------------------------------------------------------------
# Rooms
# ---------------------------------------------------------------------------

def lobby():
    bg = room_shell((8, 14, 18), (17, 22, 24), (24, 21, 18), 0.66, seed=401)
    bg = ceiling_light(bg, 300, 92, 250)
    bg = ceiling_light(bg, 1280, 92, 250)
    d = ImageDraw.Draw(bg)
    # glazed entrance, left
    art.rain_window(bg, (110, 175, 440, 560), seed=402, glass=(10, 24, 31), glow=(61, 98, 118), lit=0.42)
    d = ImageDraw.Draw(bg)
    d.rectangle([80, 155, 590, 760], outline=(16, 17, 17), width=22)
    d.line([(335, 170), (335, 745)], fill=(16, 17, 17), width=14)
    d.line([(90, 420), (580, 420)], fill=(16, 17, 17), width=10)
    # elevator, back right
    door(d, 980, 220, 300, 500, color=(31, 34, 34), frame=(14, 15, 15))
    d = ImageDraw.Draw(bg)
    d.rectangle([960, 175, 1300, 220], fill=(18, 20, 20))
    d.text((1104, 188), "4", fill=(150, 132, 96))
    # stairs far right
    for i in range(7):
        x = 1380 + i * 24
        d.rectangle([x, 700 - i * 46, 1600, 724 - i * 46], fill=(30, 29, 26))
        d.line([(x, 700 - i * 46), (x, 724 - i * 46)], fill=(14, 15, 15), width=3)
    d.line([(1360, 330), (1600, 250)], fill=(16, 17, 18), width=8)

    mid = rgba()
    m = ImageDraw.Draw(mid)
    # reception desk
    m.polygon([(760, 590), (1190, 585), (1260, 760), (700, 770)], fill=(37, 30, 23, 255))
    m.polygon([(770, 590), (1180, 586), (1186, 620), (764, 624)], fill=(58, 45, 33, 255))
    m.rectangle([720, 760, 1240, 820], fill=(24, 20, 16, 255))
    # desk lamp + ledgers
    m.rectangle([1090, 535, 1110, 590], fill=(28, 25, 20, 255))
    m.polygon([(1060, 520), (1140, 518), (1120, 545), (1080, 546)], fill=(188, 158, 108, 255))
    m.rectangle([810, 552, 930, 588], fill=(84, 74, 56, 255))
    m.rectangle([815, 557, 925, 584], fill=(148, 136, 108, 255))
    # notice board
    m.rectangle([660, 250, 870, 470], fill=(30, 26, 21, 255))
    m.rectangle([668, 258, 862, 462], fill=(62, 52, 39, 255))
    for i in range(5):
        m.rectangle([688 + (i % 2) * 84, 280 + (i // 2) * 58, 748 + (i % 2) * 84, 326 + (i // 2) * 58], fill=(172, 164, 144, 235))
    # potted plant
    m.ellipse([560, 690, 640, 755], fill=(28, 22, 18, 255))
    for i in range(6):
        m.line([(600, 700), (565 + i * 14, 590 - (i % 3) * 26)], fill=(20, 40, 25, 255), width=7)

    fore = rgba()
    f = ImageDraw.Draw(fore)
    f.rectangle([0, 0, 46, H], fill=(5, 7, 8, 255))
    f.rectangle([0, 0, W, 26], fill=(5, 7, 8, 255))
    f.polygon([(0, 780), (240, 700), (290, H), (0, H)], fill=(4, 6, 7, 235))
    # hanging pendant, close to camera
    f.line([(1460, 0), (1460, 130)], fill=(8, 8, 8, 255), width=4)
    f.polygon([(1418, 175), (1502, 175), (1488, 128), (1432, 128)], fill=(12, 12, 11, 255))
    return bg, mid, fore


def security_office():
    bg = room_shell((9, 13, 14), (18, 20, 19), (22, 21, 18), 0.72, seed=411)
    d = ImageDraw.Draw(bg)
    # monitor bank
    d.rectangle([170, 150, 910, 480], fill=(14, 15, 15))
    for i in range(4):
        x = 190 + i * 180
        d.rectangle([x, 170, x + 158, 292], fill=(11, 16, 17))
        d.rectangle([x + 6, 176, x + 152, 286], fill=(20, 32, 33))
        d.line([(x + 20, 260), (x + 70, 240), (x + 130, 252)], fill=(58, 88, 78), width=2)
    d.rectangle([1060, 180, 1370, 420], fill=(17, 18, 17))
    d.rectangle([1072, 192, 1358, 408], fill=(31, 34, 31))
    for i in range(9):
        d.line([(1072, 200 + i * 24), (1358, 200 + i * 24)], fill=(8, 10, 10), width=5)
    bg = ceiling_light(bg, 520, 74, 320, warm=(224, 208, 176))

    mid = rgba()
    m = ImageDraw.Draw(mid)
    # desk
    m.polygon([(190, 540), (1330, 532), (1420, 780), (120, 790)], fill=(38, 32, 25, 255))
    m.polygon([(190, 540), (1330, 532), (1338, 566), (184, 574)], fill=(61, 50, 36, 255))
    # keyboards, files, mug
    m.rectangle([380, 512, 610, 542], fill=(20, 21, 20, 255))
    m.rectangle([760, 508, 940, 540], fill=(20, 21, 20, 255))
    m.rectangle([1080, 486, 1210, 538], fill=(104, 92, 66, 255))
    m.rectangle([1090, 494, 1200, 530], fill=(146, 132, 94, 255))
    m.ellipse([650, 492, 700, 540], fill=(46, 41, 34, 255))
    m.arc([668, 500, 704, 532], 270, 90, fill=(46, 41, 34, 255), width=6)
    # chair
    m.rounded_rectangle([700, 620, 880, 760], radius=16, fill=(22, 20, 18, 255))
    m.rectangle([770, 750, 810, 840], fill=(18, 17, 16, 255))
    m.line([(720, 840), (860, 840)], fill=(18, 17, 16, 255), width=8)
    # filing cabinet and camera shelf
    m.rectangle([30, 430, 165, 800], fill=(29, 28, 24, 255))
    for i in range(4):
        m.rectangle([42, 450 + i * 82, 153, 514 + i * 82], fill=(37, 35, 29, 255))
        m.rectangle([86, 476 + i * 82, 110, 486 + i * 82], fill=(92, 82, 64, 255))

    fore = rgba()
    f = ImageDraw.Draw(fore)
    f.rectangle([0, 0, 34, H], fill=(4, 6, 7, 255))
    f.rectangle([0, 0, W, 20], fill=(4, 6, 7, 255))
    f.rectangle([1490, 340, 1600, 470], fill=(9, 11, 12, 255))
    f.ellipse([1520, 372, 1548, 400], fill=(44, 64, 60, 255))
    return bg, mid, fore


def night_landing():
    bg = room_shell((9, 12, 14), (17, 18, 18), (27, 22, 18), 0.7, seed=421)
    d = ImageDraw.Draw(bg)
    # 4A sealed, left; 4B center; lift right
    door(d, 180, 240, 250, 430, color=(38, 32, 25), frame=(12, 12, 12))
    door(d, 580, 235, 240, 435, color=(34, 30, 24), frame=(12, 12, 12))
    door(d, 1030, 225, 300, 450, color=(31, 34, 34), frame=(15, 16, 16))
    d.rectangle([1000, 180, 1360, 226], fill=(18, 20, 20))
    d.text((1160, 192), "4", fill=(140, 124, 92))
    for i in range(4):
        d.rectangle([1140 + i * 28, 198, 1156 + i * 28, 212], fill=(92, 82, 60))
    # corridor depth, right edge
    d.polygon([(1380, 300), (1600, 250), (1600, 780), (1380, 720)], fill=(12, 14, 14))
    bg = ceiling_light(bg, 480, 112, 240, warm=(206, 202, 172))
    bg = ceiling_light(bg, 980, 112, 200, warm=(206, 202, 172))

    mid = rgba()
    m = ImageDraw.Draw(mid)
    # seal on 4A: planks, tape, notice
    m.rectangle([170, 350, 440, 382], fill=(65, 50, 33, 255))
    m.rectangle([170, 540, 440, 572], fill=(65, 50, 33, 255))
    m.rectangle([240, 300, 370, 430], fill=(188, 180, 154, 240))
    m.rectangle([252, 316, 358, 416], outline=(110, 100, 78, 255), width=2)
    for i in range(4):
        m.line([(262, 336 + i * 20), (348, 336 + i * 20)], fill=(92, 84, 66, 255), width=3)
    m.line([(170, 470), (440, 500)], fill=(166, 154, 116, 235), width=8)
    # 4B mat and ashtray
    m.rectangle([600, 650, 800, 690], fill=(44, 37, 28, 255))
    m.ellipse([880, 650, 950, 700], fill=(30, 29, 26, 255))
    m.ellipse([898, 658, 930, 680], fill=(58, 55, 48, 255))
    # fallen flyer
    m.polygon([(950, 720), (1040, 706), (1060, 760), (968, 774)], fill=(142, 134, 112, 235))

    fore = rgba()
    f = ImageDraw.Draw(fore)
    f.rectangle([0, 0, W, 22], fill=(4, 6, 7, 255))
    f.rectangle([0, 0, 26, H], fill=(4, 6, 7, 255))
    f.polygon([(1380, H), (1600, 800), (1600, H)], fill=(4, 5, 6, 245))
    return bg, mid, fore


def plant_room():
    bg = room_shell((7, 10, 11), (14, 15, 15), (20, 19, 17), 0.76, seed=431)
    d = ImageDraw.Draw(bg)
    # boiler tank
    d.rounded_rectangle([210, 280, 560, 760], radius=56, fill=(32, 33, 31))
    d.ellipse([250, 300, 520, 370], fill=(40, 41, 37))
    d.rectangle([280, 700, 490, 790], fill=(22, 22, 20))
    # fuse board
    d.rectangle([980, 210, 1320, 520], fill=(28, 29, 27))
    d.rectangle([996, 226, 1304, 504], fill=(18, 19, 18))
    for r in range(4):
        for c in range(3):
            d.rectangle([1016 + c * 96, 250 + r * 60, 1062 + c * 96, 292 + r * 60], fill=(58, 54, 44))
            d.rectangle([1030 + c * 96, 260 + r * 60, 1048 + c * 96, 282 + r * 60], fill=(30, 29, 25))
    # pipes along ceiling and wall
    for i in range(4):
        y = 90 + i * 34
        d.line([(0, y), (980, y + 20)], fill=(47, 44, 38), width=13)
        d.line([(0, y - 2), (980, y + 18)], fill=(67, 62, 52), width=3)
    # drain
    d.ellipse([720, 740, 880, 820], fill=(14, 15, 14))
    for i in range(5):
        d.line([(740 + i * 28, 752), (740 + i * 28, 808)], fill=(31, 32, 29), width=3)
    bg = ceiling_light(bg, 760, 60, 180, warm=(214, 196, 158))

    mid = rgba()
    m = ImageDraw.Draw(mid)
    # gauge cluster
    m.rectangle([320, 430, 470, 520], fill=(50, 47, 40, 255))
    for i in range(2):
        cx = 365 + i * 66
        m.ellipse([cx - 26, 442, cx + 26, 494], fill=(188, 180, 152, 255))
        m.ellipse([cx - 20, 448, cx + 20, 488], fill=(30, 34, 31, 255))
        m.line([(cx, 468), (cx + 12, 456)], fill=(156, 46, 40, 255), width=3)
    # valve wheel
    m.ellipse([600, 430, 700, 530], outline=(84, 65, 42, 255), width=12)
    m.line([(650, 440), (650, 520)], fill=(84, 65, 42, 255), width=9)
    m.line([(610, 480), (690, 480)], fill=(84, 65, 42, 255), width=9)
    # mop and bucket
    m.line([(1390, 380), (1460, 790)], fill=(74, 60, 40, 255), width=12)
    m.polygon([(1410, 760), (1520, 758), (1498, 840), (1432, 840)], fill=(46, 52, 50, 255))
    # warning sign
    m.polygon([(860, 300), (930, 420), (790, 420)], fill=(136, 112, 48, 235))
    m.text((852, 380), "!", fill=(20, 18, 14))

    fore = rgba()
    f = ImageDraw.Draw(fore)
    f.rectangle([0, 0, W, 18], fill=(3, 5, 6, 255))
    f.rectangle([0, 0, 22, H], fill=(3, 5, 6, 255))
    f.line([(20, 170), (760, 220)], fill=(12, 13, 12, 255), width=26)
    f.line([(20, 174), (760, 224)], fill=(34, 33, 29, 255), width=4)
    return bg, mid, fore


def sealed_4a():
    bg = room_shell((8, 9, 10), (13, 13, 13), (25, 20, 17), 0.74, seed=441)
    d = ImageDraw.Draw(bg)
    # boarded window, back
    d.rectangle([980, 160, 1390, 470], fill=(9, 11, 12))
    for i in range(4):
        d.rectangle([960, 190 + i * 68, 1410, 224 + i * 68], fill=(43, 37, 28))
    # dark doorway, left
    d.rectangle([120, 190, 500, 760], fill=(8, 9, 9))
    d.rectangle([140, 210, 480, 740], fill=(11, 12, 12))
    # wallpaper seams and damp
    for i in range(8):
        d.line([(i * 210, 0), (i * 210, 700)], fill=(20, 20, 19), width=2)
    d.ellipse([600, 90, 900, 300], fill=(17, 17, 16))

    mid = rgba()
    m = ImageDraw.Draw(mid)
    # covered furniture
    m.polygon([(560, 560), (960, 540), (1010, 740), (520, 760)], fill=(118, 114, 103, 235))
    m.polygon([(590, 545), (900, 530), (940, 600), (560, 620)], fill=(138, 134, 120, 235))
    m.line([(700, 560), (680, 730)], fill=(96, 93, 84, 255), width=4)
    m.line([(820, 550), (860, 730)], fill=(96, 93, 84, 255), width=4)
    # small table, chair, cassette
    m.rectangle([1060, 580, 1320, 620], fill=(44, 35, 26, 255))
    m.rectangle([1080, 620, 1104, 760], fill=(32, 26, 20, 255))
    m.rectangle([1276, 620, 1300, 760], fill=(32, 26, 20, 255))
    m.rectangle([1150, 556, 1230, 580], fill=(26, 25, 23, 255))
    m.rectangle([1162, 560, 1218, 576], fill=(76, 68, 54, 255))
    # dark stain
    m.ellipse([840, 760, 1050, 830], fill=(28, 17, 15, 220))

    fore = rgba()
    f = ImageDraw.Draw(fore)
    f.rectangle([0, 0, W, 16], fill=(3, 4, 5, 255))
    f.rectangle([1520, 0, 1600, H], fill=(4, 5, 6, 255))
    # hanging plastic sheeting
    for i in range(7):
        x = 60 + i * 230
        f.polygon([(x, 0), (x + 120, 0), (x + 96, 240 + (i % 3) * 60), (x + 20, 220)], fill=(170, 176, 170, 26))
        f.line([(x, 0), (x + 20, 220)], fill=(120, 126, 122, 60), width=2)
    return bg, mid, fore


SCENES = {
    "lobby": lobby,
    "security_office": security_office,
    "night_landing": night_landing,
    "plant_room": plant_room,
    "sealed_4a": sealed_4a,
}


def flatten(bg, mid, fore):
    out = bg.convert("RGBA")
    out = Image.alpha_composite(out, mid)
    out = Image.alpha_composite(out, fore)
    return out.convert("RGB")


def cctv_still(image, label, seed):
    small = image.resize((800, 450), Image.LANCZOS).convert("L")
    arr = np.asarray(small).astype(np.float32) / 255.0
    arr = np.clip((arr - 0.5) * 0.82 + 0.5, 0.0, 1.0)
    arr *= 0.72
    rng = np.random.default_rng(seed)
    arr += rng.normal(0, 0.035, arr.shape)
    for y in range(0, 450, 4):
        arr[y:y + 1, :] *= 0.82
    rgb = np.stack([arr * 0.88, arr, arr * 0.84], axis=-1)
    img = Image.fromarray(np.clip(rgb * 255, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    d.rectangle([16, 16, 784, 434], outline=(120, 132, 124), width=2)
    d.text((30, 24), label, fill=(172, 186, 176))
    d.text((30, 410), "04:00:00  REC", fill=(172, 186, 176))
    d.ellipse([740, 30, 754, 44], fill=(150, 38, 34))
    return img


def dust_texture(path):
    size = 32
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    for y in range(size):
        for x in range(size):
            dx = (x - size / 2 + 0.5) / (size / 2)
            dy = (y - size / 2 + 0.5) / (size / 2)
            d = (dx * dx + dy * dy) ** 0.5
            a = max(0.0, 1.0 - d) ** 2
            px[x, y] = (244, 238, 222, int(a * 210))
    img.save(path, optimize=True)


def main():
    rooms_dir = os.path.join(ROOT, "assets", "textures", "rooms")
    cctv_dir = os.path.join(ROOT, "assets", "textures", "cctv")
    os.makedirs(rooms_dir, exist_ok=True)
    os.makedirs(cctv_dir, exist_ok=True)
    dust_texture(os.path.join(ROOT, "assets", "textures", "ui", "dust_mote.png"))
    labels = {
        "lobby": "CAM 01 LOBBY",
        "security_office": "CAM 02 SECURITY",
        "night_landing": "CAM 03 FOURTH FLOOR",
        "plant_room": "CAM 04 PLANT",
        "sealed_4a": "CAM 05 4A",
    }
    for index, name in enumerate(ROOMS):
        bg, mid, fore = SCENES[name]()
        flat = flatten(bg, mid, fore)
        flat.save(os.path.join(rooms_dir, name + ".png"), optimize=True)
        bg.save(os.path.join(rooms_dir, name + "_back.png"), optimize=True)
        mid.save(os.path.join(rooms_dir, name + "_mid.png"), optimize=True)
        fore.save(os.path.join(rooms_dir, name + "_fore.png"), optimize=True)
        still_name = "night_landing" if name == "sealed_4a" else name
        if name != "sealed_4a":
            cctv_still(flat, labels[name], 900 + index).save(
                os.path.join(cctv_dir, still_name + ".png"), optimize=True
            )
        print("caretaker room", name, os.path.getsize(os.path.join(rooms_dir, name + ".png")) // 1024, "KB")
    print("caretaker art complete")


if __name__ == "__main__":
    main()
