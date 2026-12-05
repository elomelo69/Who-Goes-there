#!/usr/bin/env python3
"""WHO GOES THERE? - cinematic environment renderer.

Every room plate is generated from code, so the art is original and belongs to
the project (see ASSET_LICENSES.md). This renderer replaces the flat vector
plates with a layered, textured, lit presentation:

  * perspective architecture (back wall, floor plane, side returns)
  * aged surface detail (plaster, wood grain, tile grout, concrete, rust)
  * contact shadows and edge light on every object
  * warm practical light pools, cold moonlight, emergency spill
  * film grain, chromatic vignette, dust in the air

Objects are drawn from the hotspot rectangles in data/rooms/rooms.json, so a
clickable hotspot is always sitting on a visible object.

Usage:
    python tools/generate_cinematic_art.py            # every room
    python tools/generate_cinematic_art.py bedroom    # one room
Requires: pillow, numpy
"""

from __future__ import annotations

import json
import math
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

def stable_seed(text: str, salt: int = 0) -> int:
    """Deterministic seed: Python's hash() is salted per process."""
    return (zlib.crc32(text.encode("utf-8")) + salt) % 100000


ROOT = Path(__file__).resolve().parent.parent
ROOMS_JSON = ROOT / "data" / "rooms" / "rooms.json"
OUT_DIR = ROOT / "assets" / "textures" / "rooms"
W, H = 1600, 900


# ---------------------------------------------------------------------------
# Palettes
# ---------------------------------------------------------------------------

def rgb(value) -> np.ndarray:
    if isinstance(value, np.ndarray):
        return value.astype(np.float32)
    value = str(value).lstrip("#")
    return np.array([int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


PALETTES = {
    "village": {
        "wall": "#4d4034", "wall2": "#342a20", "ceiling": "#241d16",
        "floor": "#3a3228", "trim": "#6b5b45", "metal": "#5b5148",
        "warm": "#ffb367", "accent": "#7d3b24",
    },
    "marsh": {
        "wall": "#39423a", "wall2": "#252c27", "ceiling": "#1c211d",
        "floor": "#2c3229", "trim": "#55604f", "metal": "#5f6a5c",
        "warm": "#ffc98a", "accent": "#4b5d4a",
    },
    "apartment": {
        "wall": "#4a4740", "wall2": "#332f2a", "ceiling": "#2a2825",
        "floor": "#3b2f25", "trim": "#5a5348", "metal": "#585e60",
        "warm": "#ffb060", "accent": "#7a3b2c",
    },
    "wet": {
        "wall": "#5c6a68", "wall2": "#3d4746", "ceiling": "#2f3736",
        "floor": "#3a3e3c", "trim": "#77827e", "metal": "#8a9494",
        "warm": "#ffc07a", "accent": "#4a6a70",
    },
    "corridor": {
        "wall": "#4d463c", "wall2": "#302b24", "ceiling": "#231f1b",
        "floor": "#33281f", "trim": "#5d5548", "metal": "#5b5f5d",
        "warm": "#ffa952", "accent": "#6d3324",
    },
    "hall": {
        "wall": "#585044", "wall2": "#372f26", "ceiling": "#2b241d",
        "floor": "#3d3226", "trim": "#6b6152", "metal": "#7c7a6c",
        "warm": "#ffc47a", "accent": "#6b2a20",
    },
    "utility": {
        "wall": "#3f4a46", "wall2": "#2a332f", "ceiling": "#232a27",
        "floor": "#2c322f", "trim": "#55605a", "metal": "#6d7772",
        "warm": "#ffb468", "accent": "#4d5f4e",
    },
    "office": {
        "wall": "#464c45", "wall2": "#2c322d", "ceiling": "#242a25",
        "floor": "#31342f", "trim": "#5c635a", "metal": "#767f78",
        "warm": "#ffbe72", "accent": "#3f5a52",
    },
    "archive": {
        "wall": "#4a4238", "wall2": "#302a22", "ceiling": "#26211b",
        "floor": "#382e23", "trim": "#5f5547", "metal": "#6a6558",
        "warm": "#ffb05e", "accent": "#5d4a32",
    },
    "lift": {
        "wall": "#4b4f4e", "wall2": "#323534", "ceiling": "#2a2d2c",
        "floor": "#34383a", "trim": "#6b7271", "metal": "#9aa4a3",
        "warm": "#ffe0a8", "accent": "#8a9192",
    },
    "sealed": {
        "wall": "#3a3a36", "wall2": "#26262a", "ceiling": "#1f1f22",
        "floor": "#2c2a26", "trim": "#4a4a44", "metal": "#5a5c5c",
        "warm": "#c9a06a", "accent": "#41372a",
    },
}

ROOM_PALETTE = {
    "bedroom": "apartment", "living_room": "apartment", "kitchen": "apartment",
    "bathroom": "wet", "neighbor": "apartment", "room_4a_past": "apartment",
    "flat_4b": "apartment", "corridor": "corridor", "landing": "corridor",
    "stairwell": "corridor", "stair_5": "corridor", "front_door": "corridor",
    "lobby": "hall", "security_office": "office", "night_landing": "corridor",
    "plant_room": "utility", "basement_landing": "utility", "laundry": "utility",
    "archive": "archive", "sealed_4a": "sealed", "lift": "lift",
    "basement_plant_stair": "utility",
    "flooded_corridor": "corridor",
    "generator_room": "utility",
    "underground_store": "archive",
    "maintenance_office": "office",
    "sealed_tunnel": "sealed",
    "forgotten_floor": "corridor",
    "old_caretaker_flat": "apartment",
    "records_office": "office",
    "communal_room": "hall",
    "child_bedroom": "apartment",
    "endless_corridor": "corridor",
    "repeating_stair": "corridor",
    "inverted_apartment": "apartment",
    "distorted_office": "office",
    "false_exit": "corridor",
    "anomaly_chamber": "sealed",
    "witness_chamber": "office",
    "first_foundation": "sealed",
    "origin_room": "sealed",
    "origin_core": "sealed",
    "final_threshold": "sealed",
    "witness_origin": "sealed",
    "nishir_ghar": "village", "nishir_uthon": "village", "nishir_pukur": "marsh",
    "shak_angin": "village", "shak_kitchen": "village",
    "shak_ghar": "village", "shak_ghat": "marsh",
}

# Architectural family per room. Changes the shell, not the props.
ROOM_FORM = {
    "bedroom": "interior", "living_room": "interior", "kitchen": "interior",
    "bathroom": "interior", "neighbor": "interior", "room_4a_past": "interior",
    "flat_4b": "interior", "corridor": "corridor", "landing": "corridor",
    "stairwell": "stair", "stair_5": "stair", "front_door": "doorway",
    "lobby": "hall", "security_office": "office", "night_landing": "corridor",
    "plant_room": "utility", "basement_landing": "utility", "laundry": "utility",
    "archive": "shelves", "sealed_4a": "sealed", "lift": "lift",
    "basement_plant_stair": "utility",
    "flooded_corridor": "corridor",
    "generator_room": "utility",
    "underground_store": "shelves",
    "maintenance_office": "office",
    "sealed_tunnel": "sealed",
    "forgotten_floor": "corridor",
    "old_caretaker_flat": "interior",
    "records_office": "office",
    "communal_room": "hall",
    "child_bedroom": "interior",
    "endless_corridor": "corridor",
    "repeating_stair": "stair",
    "inverted_apartment": "interior",
    "distorted_office": "office",
    "false_exit": "doorway",
    "anomaly_chamber": "sealed",
    "witness_chamber": "office",
    "first_foundation": "sealed",
    "origin_room": "sealed",
    "origin_core": "sealed",
    "final_threshold": "sealed",
    "witness_origin": "sealed",
    "nishir_ghar": "interior",
    "nishir_uthon": "doorway",
    "nishir_pukur": "corridor",
    "shak_angin": "interior",
    "shak_kitchen": "interior",
    "shak_ghar": "interior",
    "shak_ghat": "corridor",
}


# ---------------------------------------------------------------------------
# Noise and canvas
# ---------------------------------------------------------------------------

class Rng:
    """numpy Generator with the old randint() spelling used by the painters."""

    def __init__(self, seed: int):
        self._g = np.random.default_rng(seed)

    def randint(self, low: int, high: int) -> int:
        return int(self._g.integers(low, max(low + 1, high)))

    def random(self) -> float:
        return float(self._g.random())

    def integers(self, low: int, high: int):
        return self._g.integers(low, high)

    def normal(self, loc, scale, size):
        return self._g.normal(loc, scale, size)


def fbm(h: int, w: int, scale: float, octaves: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    total = np.zeros((h, w), dtype=np.float32)
    amplitude = 1.0
    norm = 0.0
    size = max(2, int(scale))
    while size >= 2 or norm == 0.0:
        octave = rng.random((max(2, size), max(2, size))).astype(np.float32)
        resized = np.asarray(
            Image.fromarray((octave * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC),
            dtype=np.float32,
        ) / 255.0
        total += resized * amplitude
        norm += amplitude
        amplitude *= 0.5
        size //= 2
        if octaves <= 1:
            break
        octaves -= 1
    return total / max(norm, 1e-5)


def _box_blur(arr: np.ndarray, radius: int, axis: int) -> np.ndarray:
    if radius < 1:
        return arr
    length = arr.shape[axis]
    pad = ((radius, radius), (0, 0)) if axis == 0 else ((0, 0), (radius, radius))
    padded = np.pad(arr, pad, mode="edge")
    cumulative = np.cumsum(padded, axis=axis, dtype=np.float32)
    zero_shape = list(cumulative.shape)
    zero_shape[axis] = 1
    prefix = np.concatenate([np.zeros(zero_shape, dtype=np.float32), cumulative], axis=axis)
    window = 2 * radius + 1
    upper = np.take(prefix, range(window, window + length), axis=axis)
    lower = np.take(prefix, range(0, length), axis=axis)
    return (upper - lower) / float(window)


def gaussian(arr: np.ndarray, radius: float) -> np.ndarray:
    """Separable box-blur approximation of a gaussian (PIL cannot blur mode F)."""
    if radius <= 0.5:
        return arr
    r = max(1, int(round(radius / 2.0)))
    out = np.asarray(arr, dtype=np.float32)
    for _ in range(3):
        out = _box_blur(out, r, 0)
        out = _box_blur(out, r, 1)
    return out


class Canvas:
    """Float RGB canvas with pillowy blending helpers."""

    def __init__(self, seed: int = 7):
        self.seed = seed
        self.a = np.zeros((H, W, 3), dtype=np.float32)
        self.rng = np.random.default_rng(seed)

    # -- raw ops ---------------------------------------------------------
    def add(self, color: np.ndarray, mask: np.ndarray, strength: float = 1.0) -> None:
        self.a += color[None, None, :] * (mask * strength)[:, :, None]

    def multiply(self, factor: np.ndarray) -> None:
        self.a *= np.clip(factor, 0.0, 4.0)[:, :, None]

    def over(self, image: Image.Image, opacity: float = 1.0) -> None:
        layer = np.asarray(image.convert("RGBA"), dtype=np.float32) / 255.0
        alpha = layer[:, :, 3:4] * opacity
        self.a = self.a * (1.0 - alpha) + layer[:, :, :3] * alpha

    def grade(self, lift: float = 0.012, contrast: float = 1.06, warmth: np.ndarray | None = None) -> None:
        self.a += lift
        self.a = (self.a - 0.5) * contrast + 0.5
        if warmth is not None:
            self.a *= warmth[None, None, :]
        np.clip(self.a, 0.0, 1.0, out=self.a)

    def finish(self, vignette: float = 0.55, grain: float = 0.016, bloom: float = 0.16) -> Image.Image:
        base = np.clip(self.a, 0.0, 1.0)
        # Soft bloom: only the bright end of the image bleeds.
        bright = np.clip(base - 0.62, 0.0, 1.0) * 2.4
        bleed = np.stack([
            gaussian(bright[:, :, c], 26.0) for c in range(3)
        ], axis=2)
        base = base + bleed * bloom
        # Vignette
        ys, xs = np.mgrid[0:H, 0:W]
        cx, cy = W * 0.5, H * 0.52
        d = np.sqrt(((xs - cx) / (W * 0.62)) ** 2 + ((ys - cy) / (H * 0.72)) ** 2)
        vig = np.clip(1.0 - np.clip(d - 0.35, 0.0, 2.0) * vignette, 0.18, 1.0)
        base *= vig[:, :, None]
        # Grain
        noise = self.rng.normal(0.0, grain, (H, W, 1)).astype(np.float32)
        base = base + noise
        return Image.fromarray((np.clip(base, 0.0, 1.0) * 255.0).astype(np.uint8), mode="RGB")

    # -- region helpers --------------------------------------------------
    def rect_mask(self, rect, feather: float = 0.0) -> np.ndarray:
        x0, y0, x1, y1 = [int(v) for v in rect]
        mask = np.zeros((H, W), dtype=np.float32)
        x0 = max(0, x0); y0 = max(0, y0); x1 = min(W, x1); y1 = min(H, y1)
        if x1 <= x0 or y1 <= y0:
            return mask
        mask[y0:y1, x0:x1] = 1.0
        if feather > 0.0:
            mask = gaussian(mask, feather)
        return mask

    def vgrad(self, rect, top, bottom) -> None:
        x0, y0, x1, y1 = [int(v) for v in rect]
        x0 = max(0, x0); y0 = max(0, y0); x1 = min(W, x1); y1 = min(H, y1)
        if x1 <= x0 or y1 <= y0:
            return
        t = np.linspace(0.0, 1.0, y1 - y0, dtype=np.float32)[:, None, None]
        seg = np.asarray(top, dtype=np.float32)[None, None, :] * (1 - t) + np.asarray(bottom, dtype=np.float32)[None, None, :] * t
        self.a[y0:y1, x0:x1] = seg

    def pool(self, cx: float, cy: float, rx: float, ry: float, color, strength: float = 1.0,
             falloff: float = 2.0) -> None:
        ys, xs = np.mgrid[0:H, 0:W]
        d = np.sqrt(((xs - cx * W) / (rx * W)) ** 2 + ((ys - cy * H) / (ry * H)) ** 2)
        mask = np.clip(1.0 - d, 0.0, 1.0) ** falloff
        self.a += np.asarray(color, dtype=np.float32)[None, None, :] * (mask * strength)[:, :, None]

    def shadow(self, rect, strength: float = 0.55, blur: float = 22.0, skew: float = 0.0) -> None:
        x0, y0, x1, y1 = [int(v) for v in rect]
        mask = np.zeros((H, W), dtype=np.float32)
        mask[max(0, y0):min(H, y1), max(0, x0):min(W, x1)] = 1.0
        if abs(skew) > 0.0:
            mask = np.asarray(
                Image.fromarray((mask * 255).astype(np.uint8)).transform(
                    (W, H), Image.AFFINE, (1, skew, -skew * H * 0.5, 0, 1, 0), resample=Image.BILINEAR
                ), dtype=np.float32) / 255.0
        mask = gaussian(mask, blur)
        self.a *= (1.0 - np.clip(mask * strength, 0.0, 0.85))[:, :, None]


# ---------------------------------------------------------------------------
# Surface detail
# ---------------------------------------------------------------------------

def plaster(cv: Canvas, rect, base, seed: int, strength: float = 0.30) -> None:
    """Aged painted wall: mottling, damp patches, hairline cracks."""
    x0, y0, x1, y1 = [int(v) for v in rect]
    mottle = fbm(H, W, 26, 5, seed) * 0.6 + fbm(H, W, 90, 3, seed + 3) * 0.4
    mask = cv.rect_mask(rect)
    factor = 1.0 - strength * 0.5 + mottle * strength
    cv.a *= (1.0 - mask + mask * factor)[:, :, None]
    # Damp bloom, kept to a faint smear near the ceiling line so the wall reads
    # as aged plaster rather than as painted smoke.
    damp = fbm(H, W, 30, 4, seed + 11)
    dmask = cv.rect_mask((x0, y0, x1, y0 + int((y1 - y0) * 0.22)), feather=48.0)
    dmask *= np.clip(damp - 0.62, 0.0, 1.0) * 2.2
    cv.a *= (1.0 - np.clip(dmask * mask * 0.28, 0.0, 0.30))[:, :, None]
    cv.a[..., 1] -= np.clip(dmask * mask * 0.012, 0.0, 0.02)


def wood(cv: Canvas, rect, base, seed: int, horizontal: bool = False, strength: float = 0.34) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    grain = fbm(H, W, 4, 5, seed)
    if horizontal:
        grain = np.asarray(Image.fromarray((grain * 255).astype(np.uint8)).transpose(Image.ROTATE_90),
                           dtype=np.float32) / 255.0
    streak = 0.5 + 0.5 * np.sin((np.mgrid[0:H, 0:W][0] / (6.0 if horizontal else 3.0)) + grain * 9.0)
    mask = cv.rect_mask(rect)
    factor = 1.0 - strength * 0.45 + (grain * 0.6 + streak * 0.4) * strength
    cv.a *= (1.0 - mask + mask * factor)[:, :, None]
    cv.vgrad(rect, np.asarray(base) * 1.06, np.asarray(base) * 0.9)


def tiles(cv: Canvas, rect, base, size: int, seed: int) -> None:
    """Grout-lined tile work with per-tile tone variation."""
    x0, y0, x1, y1 = [int(v) for v in rect]
    rng = np.random.default_rng(seed)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for gx in range(x0, x1, size):
        for gy in range(y0, y1, size):
            tone = 0.86 + rng.random() * 0.28
            colour = tuple(int(min(255, c * 255.0 * tone)) for c in base)
            draw.rectangle([gx + 1, gy + 1, min(gx + size - 2, x1), min(gy + size - 2, y1)],
                           fill=colour + (255,))
    draw.rectangle([x0, y0, x1, y1], outline=tuple(int(c * 255 * 0.62) for c in base) + (255,), width=3)
    cv.over(layer)
    cv.a *= (1.0 - cv.rect_mask(rect) * 0.0)[:, :, None]


def concrete(cv: Canvas, rect, base, seed: int) -> None:
    # concrete() only modulates what is already there, so the region needs a
    # base fill first; without it the floor stayed pure black.
    cv.vgrad(rect, np.asarray(base, dtype=np.float32) * 1.12, np.asarray(base, dtype=np.float32) * 0.62)
    grit = fbm(H, W, 3, 4, seed) * 0.5 + fbm(H, W, 40, 3, seed + 5) * 0.5
    mask = cv.rect_mask(rect)
    factor = 0.86 + grit * 0.30
    cv.a *= (1.0 - mask + mask * factor)[:, :, None]
    # Form-work seams
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = [int(v) for v in rect]
    for gy in range(y0, y1, 140):
        draw.line([(x0, gy), (x1, gy)], fill=(0, 0, 0, 46), width=2)
    cv.over(layer)


def planks(cv: Canvas, horizon_y: int, base, seed: int, vanishing_x: float = 0.5) -> None:
    """Perspective floor: converging board edges plus row bands."""
    x0, y0, x1, y1 = 0, horizon_y, W, H
    cv.vgrad((x0, y0, x1, y1), np.asarray(base) * 1.18, np.asarray(base) * 0.55)
    rng = np.random.default_rng(seed)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    vx = vanishing_x * W
    count = 17
    for i in range(-count, count + 1):
        far_x = vx + i * 26
        near_x = vx + i * 150
        tone = int(40 + rng.random() * 60)
        draw.line([(far_x, y0), (near_x, y1)], fill=(10, 8, 6, tone), width=max(1, int(1 + abs(i) * 0.06)))
    # Cross joints recede with the floor.
    rows = 14
    for r in range(rows):
        t = (r / rows) ** 2.1
        y = int(y0 + t * (y1 - y0))
        draw.line([(0, y), (W, y)], fill=(8, 7, 6, 34), width=1)
    cv.over(layer)
    tread = fbm(H, W, 5, 4, seed + 9)
    cv.a *= (0.9 + tread * 0.22)[:, :, None]


def skirting(cv: Canvas, y: int, height: int, colour) -> None:
    cv.vgrad((0, y, W, y + height), np.asarray(colour) * 1.1, np.asarray(colour) * 0.55)
    cv.a[y + height - 2:y + height] *= 0.6


# ---------------------------------------------------------------------------
# Vector props
# ---------------------------------------------------------------------------

def shade(color, factor: float):
    return tuple(int(max(0, min(255, c * 255.0 * factor))) for c in color)


def box_prop(cv: Canvas, rect, colour, face: float = 1.0, top: float = 1.1, edge: float = 1.35,
             radius: int = 0, detail: str = "") -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    w, h = x1 - x0, y1 - y0
    if w < 2 or h < 2:
        return
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=shade(colour, face) + (255,))
    # Lit top face and dark base give the box volume without a 3D pass.
    draw.polygon([(x0, y0), (x1, y0), (x1 - int(w * 0.06), y0 + int(h * 0.07)),
                  (x0 + int(w * 0.06), y0 + int(h * 0.07))], fill=shade(colour, top) + (255,))
    draw.rectangle([x0, y1 - max(2, int(h * 0.08)), x1, y1], fill=shade(colour, 0.55) + (255,))
    draw.line([(x0 + 1, y0 + 1), (x0 + 1, y1 - 1)], fill=shade(colour, edge) + (140,), width=1)
    draw.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=shade(colour, edge) + (120,), width=1)
    if detail == "grain":
        for gy in range(y0 + 6, y1 - 4, 9):
            draw.line([(x0 + 3, gy), (x1 - 3, gy)], fill=(0, 0, 0, 26), width=1)
    elif detail == "panel":
        inset = max(4, int(min(w, h) * 0.10))
        draw.rectangle([x0 + inset, y0 + inset, x1 - inset, y1 - inset],
                       outline=shade(colour, 0.62) + (150,), width=2)
    elif detail == "glass":
        draw.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], fill=shade(colour, 1.5) + (90,))
        draw.line([(x0 + 6, y1 - 8), (x1 - 10, y0 + 8)], fill=(210, 220, 220, 46), width=3)
    cv.over(layer)


def draw_door(cv: Canvas, rect, pal, rng, kind: str = "wood") -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 6, y0 - 4, x1 + 10, y1 + 6), 0.5, 24.0)
    frame = pal["trim"]
    box_prop(cv, (x0 - 8, y0 - 8, x1 + 8, y1 + 4), np.array(rgb(frame)), 0.78, 0.95, 1.1)
    body = np.array(rgb("#4a3a2c")) if kind == "wood" else np.array(rgb("#5a5f5c"))
    box_prop(cv, (x0, y0, x1, y1), body, 1.0, 1.12, 1.25, detail="panel" if kind == "wood" else "")
    grain = rng
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    panel_w = int((x1 - x0) * 0.62)
    px0 = x0 + int((x1 - x0) * 0.19)
    for py0, py1 in [(y0 + int((y1 - y0) * 0.12), y0 + int((y1 - y0) * 0.44)),
                     (y0 + int((y1 - y0) * 0.52), y1 - int((y1 - y0) * 0.10))]:
        draw.rectangle([px0, py0, px0 + panel_w, py1], outline=(0, 0, 0, 62), width=2)
        draw.line([(px0, py0), (px0 + panel_w, py0)], fill=(255, 235, 200, 22), width=1)
    # Handle, brass, catches the light.
    hx = x1 - int((x1 - x0) * 0.10)
    hy = y0 + int((y1 - y0) * 0.52)
    draw.ellipse([hx - 5, hy - 5, hx + 5, hy + 5], fill=(196, 158, 96, 235))
    draw.ellipse([hx - 2, hy - 2, hx + 2, hy + 2], fill=(238, 208, 150, 255))
    if kind == "sealed":
        for gy in range(y0 + 10, y1, 34):
            draw.line([(x0, gy), (x1, gy + 6)], fill=(206, 198, 172, 90), width=7)
        draw.rectangle([x0 - 4, y1 - 30, x1 + 4, y1 - 6], fill=(198, 190, 164, 120))
        draw.text((x0 + 12, y1 - 30), "SEALED  4A", fill=(40, 34, 26, 220))
    cv.over(layer)
    if kind == "peephole":
        draw_peephole(cv, rect, pal)


def draw_window(cv: Canvas, rect, pal, rng, curtain: bool = False, night: bool = True) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 10, y0 - 8, x1 + 12, y1 + 10), 0.42, 26.0)
    # Cold night beyond the glass.
    cv.vgrad((x0, y0, x1, y1), np.array(rgb("#16283a")), np.array(rgb("#0b1620")))
    cv.pool((x0 + x1) / 2 / W, (y0 + y1) / 2 / H, (x1 - x0) / W * 0.9, (y1 - y0) / H * 0.8,
            rgb("#2e4f6e"), 0.22, 1.6)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    frame = shade(np.array(rgb(pal["trim"])), 0.9)
    draw.rectangle([x0 - 10, y0 - 10, x1 + 10, y1 + 10], outline=frame + (255,), width=12)
    mx = (x0 + x1) // 2
    my = y0 + int((y1 - y0) * 0.46)
    draw.rectangle([mx - 5, y0, mx + 5, y1], fill=frame + (255,))
    draw.rectangle([x0, my - 4, x1, my + 4], fill=frame + (255,))
    # Rain on the glass.
    for _ in range(70):
        rx = rng.randint(x0 + 6, x1 - 6)
        ry = rng.randint(y0 + 4, y1 - 10)
        length = rng.randint(8, 44)
        draw.line([(rx, ry), (rx - 2, min(y1 - 2, ry + length))], fill=(178, 202, 218, rng.randint(16, 42)), width=1)
    # Sill
    draw.rectangle([x0 - 18, y1 + 8, x1 + 18, y1 + 20], fill=shade(np.array(rgb(pal["trim"])), 1.05) + (255,))
    cv.over(layer)
    if curtain:
        draw_curtain(cv, (x0 - 30, y0 - 14, x1 + 10, y1 + 24), pal)


def draw_curtain(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    width = int((x1 - x0) * 0.42)
    for side in (0, 1):
        bx = x0 if side == 0 else x1 - width
        for i in range(7):
            offset = i * width / 7
            alpha = 118 + (i % 2) * 34
            draw.polygon([
                (bx + offset, y0), (bx + offset + width / 7 + 2, y0),
                (bx + offset + width / 7 + 10, y1), (bx + offset - 2, y1),
            ], fill=(58, 52, 44, alpha))
    cv.over(layer)


def draw_mirror(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 4, y0 - 4, x1 + 8, y1 + 8), 0.4, 18.0)
    box_prop(cv, (x0 - 6, y0 - 6, x1 + 6, y1 + 6), np.array(rgb(pal["trim"])), 0.8, 1.0, 1.2)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rectangle([x0, y0, x1, y1], fill=(74, 88, 92, 255))
    # A dim version of the room, seen in the glass: floor line and a soft falloff.
    draw.rectangle([x0, y0 + (y1 - y0) * 0.58, x1, y1], fill=(42, 50, 52, 255))
    for i in range(6):
        t = i / 5.0
        draw.line([(x0 + 4, y0 + (y1 - y0) * t), (x1 - 4, y0 + (y1 - y0) * (t * 0.6 + 0.2))],
                  fill=(168, 190, 196, 28), width=2)
    draw.line([(x0 + 8, y1 - 14), (x1 - 20, y0 + 12)], fill=(212, 226, 226, 46), width=5)
    draw.rectangle([x0, y0, x1, y1], outline=(196, 204, 200, 70), width=2)
    cv.over(layer)
    cv.pool((x0 + x1) / 2 / W, (y0 + y1) / 2 / H, (x1 - x0) / W * 0.8, (y1 - y0) / H * 0.8,
            rgb("#6d8a93"), 0.12, 1.8)


def draw_clock(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    r = max(10, int(min(x1 - x0, y1 - y0) * 0.42))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([cx - r - 5, cy - r - 5, cx + r + 5, cy + r + 5], fill=(24, 22, 19, 255))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(206, 198, 176, 255))
    for i in range(12):
        a = i * math.pi / 6.0
        draw.line([(cx + math.sin(a) * r * 0.82, cy - math.cos(a) * r * 0.82),
                   (cx + math.sin(a) * r * 0.92, cy - math.cos(a) * r * 0.92)], fill=(40, 38, 34, 220), width=2)
    draw.line([(cx, cy), (cx + r * 0.38, cy - r * 0.42)], fill=(30, 28, 26, 235), width=3)
    draw.line([(cx, cy), (cx + r * 0.16, cy - r * 0.62)], fill=(30, 28, 26, 235), width=4)
    cv.over(layer)


def draw_photo(cv: Canvas, rect, pal, rng) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 3, y0 - 3, x1 + 5, y1 + 6), 0.45, 12.0)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rectangle([x0, y0, x1, y1], fill=(46, 40, 32, 255), outline=(96, 86, 68, 255), width=2)
    draw.rectangle([x0 + 5, y0 + 5, x1 - 5, y1 - 5], fill=(122, 112, 92, 255))
    # Two small figures, deliberately indistinct.
    mid = (y0 + y1) // 2
    for i, fx in enumerate((0.34, 0.6)):
        px = x0 + (x1 - x0) * fx
        draw.ellipse([px - 5, mid - 16, px + 5, mid - 6], fill=(52, 48, 42, 210))
        draw.rectangle([px - 6, mid - 6, px + 6, mid + 18], fill=(52, 48, 42, 210))
    cv.over(layer)


def draw_notice(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 3, y0 - 3, x1 + 6, y1 + 8), 0.4, 14.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#5a4a34")), 0.95, 1.05, 1.2)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rectangle([x0 + 6, y0 + 6, x1 - 6, y1 - 6], fill=(188, 180, 158, 255))
    for i in range(int((y1 - y0) / 14)):
        yy = y0 + 14 + i * 14
        if yy > y1 - 10:
            break
        draw.line([(x0 + 12, yy), (x1 - 12 - (i % 3) * 8, yy)], fill=(62, 56, 46, 150), width=1)
    cv.over(layer)


def draw_bed(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 12, y1 - 40, x1 + 16, y1 + 26), 0.62, 26.0)
    box_prop(cv, (x0 - 8, y0 - 6, x1 + 8, y0 + int((y1 - y0) * 0.42)), np.array(rgb("#4e4234")), 1.0, 1.1, 1.3)
    box_prop(cv, (x0, y0 + int((y1 - y0) * 0.38), x1, y1), np.array(rgb("#6b6659")), 0.95, 1.06, 1.18)
    # Pillow and folded quilt.
    box_prop(cv, (x0 + 6, y0 + int((y1 - y0) * 0.40), x0 + int((x1 - x0) * 0.42), y0 + int((y1 - y0) * 0.56)),
             np.array(rgb("#8b8375")), 1.0, 1.12, 1.2)
    box_prop(cv, (x0, y1 - int((y1 - y0) * 0.34), x1, y1 - int((y1 - y0) * 0.1)),
             np.array(rgb("#5c5145")), 0.92, 1.0, 1.1)


def draw_sofa(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 10, y1 - 30, x1 + 12, y1 + 20), 0.6, 24.0)
    box_prop(cv, (x0, y0, x1, y0 + int((y1 - y0) * 0.55)), np.array(rgb("#4d4640")), 0.9, 1.0, 1.15, radius=6)
    box_prop(cv, (x0, y0 + int((y1 - y0) * 0.45), x1, y1), np.array(rgb("#5a5249")), 1.0, 1.08, 1.2, radius=6)
    for i in (1, 2):
        sx = x0 + (x1 - x0) * i / 3.0
        box_prop(cv, (sx - 14, y0 + int((y1 - y0) * 0.48), sx + 14, y0 + int((y1 - y0) * 0.64)),
                 np.array(rgb("#675d51")), 1.0, 1.1, 1.15, radius=4)


def draw_table(cv: Canvas, rect, pal, desk: bool = False) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y1 - 20, x1 + 10, y1 + 30), 0.62, 26.0)
    top_h = int((y1 - y0) * (0.22 if not desk else 0.3))
    wood_c = np.array(rgb("#4a3a2a"))
    box_prop(cv, (x0, y0, x1, y0 + top_h), wood_c, 1.15, 1.28, 1.4, detail="grain")
    if desk:
        box_prop(cv, (x0 + 6, y0 + top_h, x1 - 6, y1 - 8), np.array(rgb("#3c2f22")), 0.92, 1.0, 1.1)
        box_prop(cv, (x0 + 20, y0 + top_h + 14, (x0 + x1) // 2 - 6, y0 + top_h + 44),
                 np.array(rgb("#2f251b")), 0.9, 1.0, 1.05)
    else:
        for lx in (x0 + 10, x1 - 26):
            box_prop(cv, (lx, y0 + top_h, lx + 16, y1), wood_c, 0.8, 0.9, 1.0, detail="grain")


def draw_chair(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 6, y1 - 26, x1 + 8, y1 + 18), 0.55, 20.0)
    wood_c = np.array(rgb("#43352a"))
    box_prop(cv, (x0, y0 + int((y1 - y0) * 0.42), x1, y0 + int((y1 - y0) * 0.56)), wood_c, 1.15, 1.25, 1.35,
             detail="grain")
    box_prop(cv, (x0 + 4, y0, x1 - 4, y0 + int((y1 - y0) * 0.40)), wood_c, 0.9, 1.0, 1.1, detail="grain")
    for lx in (x0 + 6, x1 - 12):
        box_prop(cv, (lx, y0 + int((y1 - y0) * 0.54), lx + 7, y1), wood_c, 0.8, 0.9, 1.0)


def draw_shelves(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y0 - 6, x1 + 12, y1 + 12), 0.5, 22.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#3e3428")), 0.95, 1.05, 1.15)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rows = max(2, int((y1 - y0) / 62))
    rng = Rng(int(rect[0]) + 5)
    for r in range(rows):
        sy = y0 + int((y1 - y0) * (r + 0.92) / rows)
        draw.rectangle([x0 + 4, sy - 5, x1 - 4, sy], fill=(26, 21, 16, 255))
        bx = x0 + 10
        while bx < x1 - 16:
            bw = rng.randint(6, 16)
            bh = rng.randint(24, 48)
            tone = rng.randint(40, 74)
            draw.rectangle([bx, sy - 5 - bh, bx + bw, sy - 6],
                           fill=(tone, int(tone * 0.82), int(tone * 0.62), 255))
            bx += bw + rng.randint(1, 4)
    cv.over(layer)


def draw_cabinet(cv: Canvas, rect, pal, drawers: int = 2) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 6, y0 - 4, x1 + 10, y1 + 10), 0.5, 18.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#463a2c")), 1.0, 1.1, 1.22)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for i in range(drawers):
        dy0 = y0 + int((y1 - y0) * (i / drawers)) + 6
        dy1 = y0 + int((y1 - y0) * ((i + 1) / drawers)) - 6
        draw.rectangle([x0 + 8, dy0, x1 - 8, dy1], outline=(0, 0, 0, 90), width=2)
        cx = (x0 + x1) // 2
        draw.rectangle([cx - 14, dy0 + (dy1 - dy0) // 2 - 2, cx + 14, dy0 + (dy1 - dy0) // 2 + 2],
                       fill=(178, 146, 92, 230))
    cv.over(layer)


def draw_sink(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 6, y1 - 16, x1 + 8, y1 + 22), 0.55, 18.0)
    box_prop(cv, (x0, y0, x1, y0 + int((y1 - y0) * 0.32)), np.array(rgb("#7d827e")), 1.0, 1.15, 1.3)
    box_prop(cv, (x0 + 4, y0 + int((y1 - y0) * 0.28), x1 - 4, y1), np.array(rgb("#8c918c")), 0.85, 1.0, 1.15)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([x0 + 10, y0 + int((y1 - y0) * 0.1), x1 - 10, y0 + int((y1 - y0) * 0.34)],
                 fill=(70, 76, 76, 255))
    draw.arc([x0 + 10, y0 + int((y1 - y0) * 0.1), x1 - 10, y0 + int((y1 - y0) * 0.34)], 200, 340,
             fill=(190, 200, 198, 90), width=2)
    # Tap
    draw.rectangle([(x0 + x1) // 2 - 4, y0 - 18, (x0 + x1) // 2 + 4, y0 + 8], fill=(186, 192, 188, 255))
    draw.arc([(x0 + x1) // 2 - 4, y0 - 30, (x0 + x1) // 2 + 30, y0 + 2], 180, 270, fill=(186, 192, 188, 255), width=7)
    cv.over(layer)


def draw_tub(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y1 - 20, x1 + 10, y1 + 26), 0.6, 24.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#a3a79f")), 0.92, 1.05, 1.2, radius=18)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle([x0 + 12, y0 + 12, x1 - 12, y1 - 24], radius=14, fill=(56, 62, 62, 255))
    draw.line([(x0 + 20, y0 + 20), (x1 - 20, y0 + 20)], fill=(150, 162, 162, 60), width=2)
    cv.over(layer)


def draw_boiler(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 10, y1 - 30, x1 + 12, y1 + 26), 0.6, 24.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#5a5548")), 0.95, 1.08, 1.2, radius=14)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # Rust bloom and a round pressure face.
    rng = Rng(int(rect[0]))
    for _ in range(40):
        rx = rng.randint(x0, max(x0 + 1, x1))
        ry = rng.randint(y0, max(y0 + 1, y1))
        r = rng.randint(3, 16)
        draw.ellipse([rx - r, ry - r, rx + r, ry + r], fill=(96, 58, 34, rng.randint(10, 34)))
    cx, cy = (x0 + x1) // 2, y0 + int((y1 - y0) * 0.36)
    r = max(9, min(x1 - x0, y1 - y0) // 8)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(198, 192, 168, 255))
    draw.arc([cx - r, cy - r, cx + r, cy + r], 140, 220, fill=(140, 30, 26, 255), width=4)
    draw.line([(cx, cy), (cx + r * 0.5, cy - r * 0.4)], fill=(38, 34, 30, 255), width=3)
    cv.over(layer)


def draw_pipes(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    count = 3
    for i in range(count):
        px = x0 + int((x1 - x0) * (i + 0.5) / count)
        draw.line([(px, y0), (px, y1)], fill=(74, 72, 62, 255), width=18)
        draw.line([(px - 5, y0), (px - 5, y1)], fill=(132, 128, 110, 110), width=3)
        for gy in range(y0 + 20, y1, 90):
            draw.rectangle([px - 12, gy, px + 12, gy + 12], fill=(58, 56, 48, 255))
    cv.over(layer)


def draw_monitors(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y0 - 6, x1 + 12, y1 + 12), 0.5, 20.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#2b2e2c")), 0.9, 1.0, 1.1, radius=8)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cols = 2
    rows = 2
    for r in range(rows):
        for c in range(cols):
            mx0 = x0 + 8 + c * (x1 - x0 - 16) // cols
            mx1 = x0 + 8 + (c + 1) * (x1 - x0 - 16) // cols - 6
            my0 = y0 + 8 + r * (y1 - y0 - 16) // rows
            my1 = y0 + 8 + (r + 1) * (y1 - y0 - 16) // rows - 6
            draw.rectangle([mx0, my0, mx1, my1], fill=(30, 44, 40, 255), outline=(18, 20, 19, 255), width=2)
            for gy in range(my0 + 4, my1 - 2, 4):
                draw.line([(mx0 + 3, gy), (mx1 - 3, gy)], fill=(64, 96, 84, 60), width=1)
            # A figure on one feed, no bigger than a few pixels.
            if r == 0 and c == 1:
                fx = (mx0 + mx1) // 2
                fy = my1 - 10
                draw.rectangle([fx - 2, fy - 10, fx + 2, fy], fill=(188, 200, 186, 190))
    cv.over(layer)


def draw_panel(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 4, y0 - 4, x1 + 8, y1 + 10), 0.45, 14.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#4f5350")), 0.95, 1.05, 1.15, radius=4)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rng = Rng(int(rect[0]) + 2)
    for i in range(6):
        gx = x0 + 10 + (i % 2) * ((x1 - x0) // 2)
        gy = y0 + 12 + (i // 2) * ((y1 - y0) // 3)
        draw.rectangle([gx, gy, gx + 16, gy + 12], fill=(30, 32, 30, 255))
        draw.ellipse([gx + 20, gy + 2, gx + 28, gy + 10],
                     fill=(190, 60, 40, 255) if rng.random() > 0.6 else (60, 96, 70, 255))
    cv.over(layer)


def draw_lamp(cv: Canvas, rect, pal, floor_lamp: bool = False) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx = (x0 + x1) // 2
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    if floor_lamp:
        draw.line([(cx, y0 + 20), (cx, y1)], fill=(60, 58, 52, 255), width=5)
        draw.line([(cx - 18, y1), (cx + 18, y1)], fill=(60, 58, 52, 255), width=4)
    shade_w = min(x1 - x0, 70)
    draw.polygon([(cx - shade_w // 2, y0 + 34), (cx + shade_w // 2, y0 + 34),
                  (cx + shade_w // 3, y0 + 6), (cx - shade_w // 3, y0 + 6)], fill=(150, 132, 104, 255))
    draw.ellipse([cx - shade_w // 3, y0 + 2, cx + shade_w // 3, y0 + 14], fill=(178, 160, 128, 255))
    cv.over(layer)
    cv.pool(cx / W, (y0 + 20) / H, 0.20, 0.24, rgb("#ffbe6e"), 0.20, 2.4)


def draw_elevator(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y0 - 8, x1 + 12, y1 + 8), 0.55, 20.0)
    box_prop(cv, (x0 - 8, y0 - 10, x1 + 8, y1 + 4), np.array(rgb(pal["metal"])), 0.7, 0.85, 1.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#5e6662")), 0.9, 1.0, 1.1)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    seam = (x0 + x1) // 2
    draw.line([(seam, y0 + 2), (seam, y1 - 2)], fill=(20, 22, 21, 235), width=3)
    draw.line([(x0 + 8, y0 + 2), (x0 + 8, y1 - 2)], fill=(255, 240, 210, 26), width=2)
    draw.rectangle([x1 - 26, y0 + 16, x1 - 16, y0 + 44], fill=(28, 30, 29, 255))
    draw.ellipse([x1 - 24, y0 + 20, x1 - 18, y0 + 26], fill=(210, 160, 70, 255))
    cv.over(layer)


def draw_stairs(cv: Canvas, rect, pal, going_up: bool = True) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    steps = 7
    base = np.array(rgb("#443a2e"))
    for i in range(steps):
        t0 = i / steps
        t1 = (i + 1) / steps
        sy0 = y0 + (y1 - y0) * (t0 if going_up else (1 - t1))
        sy1 = y0 + (y1 - y0) * (t1 if going_up else (1 - t0))
        shade_f = 1.25 - t0 * 0.6
        draw.polygon([
            (x0 + (x1 - x0) * t0 * 0.28, sy1),
            (x1 - (x1 - x0) * t0 * 0.28, sy1),
            (x1 - (x1 - x0) * t1 * 0.28, sy0),
            (x0 + (x1 - x0) * t1 * 0.28, sy0),
        ], fill=shade(base, shade_f) + (255,))
        draw.line([(x0 + (x1 - x0) * t0 * 0.28, sy1), (x1 - (x1 - x0) * t0 * 0.28, sy1)],
                  fill=(255, 236, 200, 30), width=2)
    cv.over(layer)


def draw_tv(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 6, y1 - 18, x1 + 10, y1 + 20), 0.55, 20.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#26282a")), 0.9, 1.0, 1.1, radius=6)
    cv.vgrad((x0 + 6, y0 + 6, x1 - 6, y1 - 6), np.array(rgb("#1a2222")), np.array(rgb("#0d1414")))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for gy in range(y0 + 8, y1 - 6, 3):
        draw.line([(x0 + 8, gy), (x1 - 8, gy)], fill=(70, 96, 92, 32), width=1)
    draw.line([(x0 + 10, y1 - 14), (x1 - 26, y0 + 12)], fill=(190, 210, 206, 22), width=4)
    cv.over(layer)


def draw_fridge(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 8, y1 - 24, x1 + 12, y1 + 22), 0.58, 22.0)
    box_prop(cv, (x0, y0, x1, y0 + int((y1 - y0) * 0.42)), np.array(rgb("#8e928c")), 1.0, 1.12, 1.25)
    box_prop(cv, (x0, y0 + int((y1 - y0) * 0.40), x1, y1), np.array(rgb("#9aa09a")), 0.92, 1.02, 1.15)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.line([(x0 + 6, y0 + int((y1 - y0) * 0.40)), (x1 - 6, y0 + int((y1 - y0) * 0.40))],
              fill=(40, 44, 42, 220), width=3)
    draw.rectangle([x1 - 22, y0 + 12, x1 - 16, y0 + 60], fill=(52, 56, 54, 255))
    cv.over(layer)


def draw_radiator(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 4, y0 - 4, x1 + 6, y1 + 8), 0.45, 14.0)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    fins = max(3, (x1 - x0) // 18)
    for i in range(fins):
        fx = x0 + (x1 - x0) * i // fins
        draw.rectangle([fx, y0, fx + int((x1 - x0) / fins * 0.62), y1], fill=(142, 138, 122, 255))
        draw.line([(fx + 1, y0 + 2), (fx + 1, y1 - 2)], fill=(206, 200, 180, 90), width=1)
    draw.rectangle([x0, y0, x1, y0 + 6], fill=(110, 106, 92, 255))
    cv.over(layer)


def draw_paper_stack(cv: Canvas, rect, pal, kind: str = "ledger") -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 3, y1 - 6, x1 + 6, y1 + 10), 0.5, 10.0)
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#8c8672")), 0.95, 1.1, 1.2)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.line([(x0, y0 + 3), (x1, y0 + 3)], fill=(52, 44, 34, 200), width=2)
    for gy in range(y0 + 8, y1 - 3, 6):
        draw.line([(x0 + 4, gy), (x1 - 6, gy)], fill=(70, 60, 46, 90), width=1)
    cv.over(layer)


def draw_mug(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle([x0, y0, x1 - 8, y1], radius=4, fill=(176, 168, 148, 255))
    draw.arc([x1 - 16, y0 + 6, x1 + 4, y1 - 6], 270, 90, fill=(176, 168, 148, 255), width=4)
    draw.ellipse([x0 + 2, y0, x1 - 10, y0 + 8], fill=(46, 38, 30, 255))
    cv.over(layer)


def draw_keypad(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    box_prop(cv, (x0, y0, x1, y1), np.array(rgb("#43483f")), 0.95, 1.05, 1.15, radius=4)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for r in range(3):
        for c in range(3):
            bx = x0 + 8 + c * (x1 - x0 - 16) // 3
            by = y0 + 8 + r * (y1 - y0 - 16) // 3
            draw.rectangle([bx, by, bx + 8, by + 6], fill=(176, 172, 152, 210))
    cv.over(layer)


def draw_entrance(cv: Canvas, rect, pal, rng) -> None:
    """Glass entrance doors onto the street: two leaves, a transom, a mat."""
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 10, y0 - 8, x1 + 14, y1 + 10), 0.5, 26.0)
    cv.vgrad((x0 + 8, y0 + 8, x1 - 8, y1 - 8), np.array(rgb("#16242c")), np.array(rgb("#0a1218")))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    frame = shade(np.array(rgb(pal["metal"])), 0.85)
    draw.rectangle([x0, y0, x1, y1], outline=frame + (255,), width=12)
    mid = (x0 + x1) // 2
    draw.rectangle([mid - 6, y0, mid + 6, y1], fill=frame + (255,))
    ty = y0 + int((y1 - y0) * 0.18)
    draw.rectangle([x0, ty, x1, ty + 8], fill=frame + (255,))
    for _ in range(34):
        rx = rng.randint(x0 + 14, x1 - 14)
        ry = rng.randint(y0 + 14, y1 - 16)
        draw.line([(rx, ry), (rx - 3, ry + rng.randint(10, 40))], fill=(150, 180, 196, 26), width=1)
    draw.rectangle([x0 + 30, y1 + 4, x1 - 30, y1 + 22], fill=(36, 34, 30, 235))
    cv.over(layer)
    cv.pool((x0 + x1) / 2 / W, 0.55, 0.24, 0.34, rgb("#3d6a86"), 0.14, 1.8)


def draw_gauge(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    r = max(9, int(min(x1 - x0, y1 - y0) * 0.44))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4], fill=(52, 52, 45, 255))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(196, 190, 166, 255))
    draw.arc([cx - r, cy - r, cx + r, cy + r], 130, 230, fill=(140, 30, 26, 255), width=3)
    draw.line([(cx, cy), (cx + r * 0.55, cy - r * 0.35)], fill=(40, 36, 30, 255), width=2)
    draw.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(40, 36, 30, 255))
    cv.over(layer)


def draw_figure(cv: Canvas, rect, pal, alpha: int = 90) -> None:
    """A distant silhouette standing in the room. Used sparingly."""
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx = (x0 + x1) // 2
    hgt = y1 - y0
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([cx - hgt * 0.055, y0, cx + hgt * 0.055, y0 + hgt * 0.11], fill=(6, 7, 8, alpha))
    draw.polygon([
        (cx - hgt * 0.09, y0 + hgt * 0.10), (cx + hgt * 0.09, y0 + hgt * 0.10),
        (cx + hgt * 0.12, y1), (cx - hgt * 0.12, y1),
    ], fill=(6, 7, 8, alpha))
    cv.over(layer, 0.9)


# ---------------------------------------------------------------------------
# Object dispatch
# ---------------------------------------------------------------------------

def draw_object(cv: Canvas, hotspot: dict, pal: dict, rng) -> None:
    rect = _rect(hotspot)
    ident = str(hotspot.get("id", "")).lower()
    x0, y0, x1, y1 = rect
    if x1 - x0 < 3 or y1 - y0 < 3:
        return
    floor_like = (y0 + y1) * 0.5 > 0.62
    if ident in ("window",) or ident.endswith("_window"):
        draw_window(cv, rect, pal, rng, curtain=False)
    elif ident in ("door", "front_door", "exit", "apartment_door", "neighbor_door", "sealed_door",
                   "bedroom_door", "living_door", "bathroom_door", "kitchen_door", "service_door"):
        kind = "sealed" if "sealed" in ident else "wood"
        draw_door(cv, rect, pal, rng, kind)
    elif ident in ("peephole",):
        draw_peephole(cv, rect, pal)
    elif ident in ("locks", "chain", "handle"):
        draw_hardware(cv, rect, pal, ident)
    elif ident in ("floor_light", "light", "bulb"):
        draw_lamp(cv, rect, pal, floor_lamp=False)
    elif ident in ("mirror",):
        draw_mirror(cv, rect, pal)
    elif ident in ("clock",):
        draw_clock(cv, rect, pal)
    elif ident in ("photos", "photograph", "staff_photo", "flyer", "notice", "seal_notice", "sign"):
        if ident in ("notice", "seal_notice", "sign", "flyer"):
            draw_notice(cv, rect, pal)
        else:
            draw_photos_row(cv, rect, pal, rng)
    elif ident == "bed":
        draw_bed(cv, rect, pal)
    elif ident == "sofa":
        draw_sofa(cv, rect, pal)
    elif ident in ("table", "desk", "console"):
        draw_table(cv, rect, pal, desk=ident in ("desk", "console"))
    elif ident == "chair":
        draw_chair(cv, rect, pal)
    elif ident in ("shelves",):
        draw_shelves(cv, rect, pal)
    elif ident in ("cabinet", "wardrobe", "drawer", "basket"):
        draw_cabinet(cv, rect, pal, 2 if ident != "wardrobe" else 2)
    elif ident in ("sink", "tap"):
        draw_sink(cv, rect, pal)
    elif ident == "tub":
        draw_tub(cv, rect, pal)
    elif ident in ("boiler",):
        draw_boiler(cv, rect, pal)
    elif ident in ("pipes", "pipe"):
        draw_pipes(cv, rect, pal)
    elif ident in ("monitors",):
        draw_monitors(cv, rect, pal)
    elif ident in ("panel", "fuse", "gauge"):
        draw_panel(cv, rect, pal)
    elif ident in ("lift", "elevator"):
        draw_elevator(cv, rect, pal)
    elif ident in ("entrance",):
        draw_entrance(cv, rect, pal, rng)
    elif ident in ("gauge",):
        draw_gauge(cv, rect, pal)
    elif ident in ("stairs", "descend", "up"):
        draw_stairs(cv, rect, pal, going_up=ident != "descend")
    elif ident == "tv":
        draw_tv(cv, rect, pal)
    elif ident == "fridge":
        draw_fridge(cv, rect, pal)
    elif ident == "radiator":
        draw_radiator(cv, rect, pal)
    elif ident in ("ledger", "sheet", "record", "cassette"):
        draw_paper_stack(cv, rect, pal, ident)
    elif ident in ("mugs", "kettle"):
        draw_mug(cv, rect, pal)
    elif ident in ("phone",):
        draw_phone(cv, rect, pal)
    elif ident in ("damp",):
        cv.shadow(rect, 0.35, 30.0)
        mask = cv.rect_mask(rect, feather=22.0)
        cv.a *= (1.0 - mask * 0.35)[:, :, None]
    elif ident in ("drain",):
        draw_drain(cv, rect, pal)
    elif ident in ("lamp",):
        draw_lamp(cv, rect, pal, floor_lamp=True)
    elif ident in ("wardrobe",):
        draw_cabinet(cv, rect, pal, 2)
    elif ident in ("pot", "vessels", "turmeric", "hearth", "tulsi", "niche",
                   "shankha", "tree", "water", "signs"):
        draw_folk_prop(cv, rect, pal, rng, ident)
    else:
        # Anything without a bespoke painter still becomes a believable fixture:
        # wall-mounted if it sits high, standing furniture if it sits low.
        if floor_like:
            draw_generic_furniture(cv, rect, pal)
        else:
            draw_generic_fixture(cv, rect, pal)


def draw_folk_prop(cv: Canvas, rect, pal, rng, ident: str) -> None:
    """Bengali village props: matkas, a chulha, tulsi, a banyan, the tank."""
    x0, y0, x1, y1 = [int(v) for v in rect]
    if x1 - x0 < 4 or y1 - y0 < 4:
        return
    w, h = x1 - x0, y1 - y0
    cx = (x0 + x1) // 2
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    if ident == "pot":
        cv.shadow((x0 - 4, y1 - h * 0.18, x1 + 6, y1 + 18), 0.5, 16.0)
        draw.ellipse([x0 + w * 0.10, y0 + h * 0.16, x1 - w * 0.10, y1], fill=(86, 48, 32, 255))
        draw.ellipse([x0 + w * 0.24, y0, x1 - w * 0.24, y0 + h * 0.30], fill=(108, 62, 40, 255))
        draw.ellipse([x0 + w * 0.29, y0 + h * 0.04, x1 - w * 0.29, y0 + h * 0.22], fill=(34, 22, 16, 255))
        draw.arc([x0 + w * 0.16, y0 + h * 0.28, x1 - w * 0.16, y1 - h * 0.06], 200, 330,
                 fill=(198, 132, 84, 64), width=3)
        cv.pool(cx / W, (y0 + h * 0.45) / H, w / W * 0.55, h / H * 0.6,
                rgb(pal["warm"]), 0.07, 2.4)
    elif ident == "vessels":
        cv.shadow((x0 - 4, y1 - 14, x1 + 8, y1 + 18), 0.5, 18.0)
        for i, (fx, fy, fw, fh) in enumerate(((0.00, 0.34, 0.46, 0.66), (0.52, 0.10, 0.44, 0.90), (0.22, 0.02, 0.34, 0.40))):
            px0 = x0 + w * fx
            py0 = y0 + h * fy
            pw = w * fw
            ph = h * fh
            draw.ellipse([px0, py0 + ph * 0.18, px0 + pw, py0 + ph], fill=(96, 58, 36, 255))
            draw.ellipse([px0 + pw * 0.16, py0, px0 + pw * 0.84, py0 + ph * 0.34], fill=(118, 72, 46, 255))
            draw.ellipse([px0 + pw * 0.22, py0 + ph * 0.04, px0 + pw * 0.78, py0 + ph * 0.24], fill=(30, 20, 15, 255))
    elif ident == "turmeric":
        cv.shadow((x0 - 6, y1 - 12, x1 + 8, y1 + 14), 0.5, 14.0)
        draw.ellipse([x0, y0 + h * 0.28, x1, y1], fill=(120, 104, 78, 255))
        draw.ellipse([x0 + 4, y0 + h * 0.34, x1 - 4, y1 - 4], fill=(46, 38, 28, 255))
        draw.ellipse([x0 + w * 0.18, y0 + h * 0.38, x1 - w * 0.18, y1 - h * 0.16], fill=(212, 158, 40, 255))
        draw.ellipse([x0 + w * 0.30, y0 + h * 0.42, x1 - w * 0.30, y0 + h * 0.64], fill=(238, 190, 82, 180))
        cv.pool(cx / W, (y0 + h * 0.6) / H, w / W * 0.8, h / H * 0.9,
                rgb("#e0a83c"), 0.16, 2.0)
    elif ident == "hearth":
        cv.shadow((x0 - 8, y1 - 20, x1 + 10, y1 + 18), 0.55, 20.0)
        draw.rectangle([x0, y0 + h * 0.24, x1, y1], fill=(64, 44, 34, 255))
        for row in range(3):
            for col in range(3):
                bx = x0 + 4 + col * (w - 8) / 3
                by = y0 + h * 0.26 + row * h * 0.22
                draw.rectangle([bx, by, bx + (w - 8) / 3 - 3, by + h * 0.18 - 3], fill=(88, 58, 42, 255))
        draw.ellipse([x0 + w * 0.18, y0 + h * 0.34, x1 - w * 0.18, y1 - h * 0.06], fill=(16, 10, 8, 255))
        draw.ellipse([x0 + w * 0.30, y1 - h * 0.22, x1 - w * 0.30, y1 - h * 0.04], fill=(198, 84, 30, 235))
        draw.ellipse([x0 + w * 0.40, y1 - h * 0.16, x1 - w * 0.40, y1 - h * 0.07], fill=(248, 176, 70, 255))
        cv.pool(cx / W, (y0 + h * 0.55) / H, w / W * 0.9, h / H * 0.8,
                rgb(pal["warm"]), 0.18, 1.6)
    elif ident == "tulsi":
        cv.shadow((x0 - 6, y1 - 16, x1 + 8, y1 + 16), 0.5, 18.0)
        draw.rectangle([x0, y1 - h * 0.30, x1, y1], fill=(96, 68, 44, 255))
        draw.rectangle([x0 + 4, y1 - h * 0.26, x1 - 4, y1 - 6], fill=(58, 40, 26, 255))
        draw.line([(cx, y1 - h * 0.28), (cx, y0 + h * 0.18)], fill=(74, 58, 34, 255), width=5)
        for i in range(7):
            a = i * 0.9
            lx = cx + math.cos(a) * w * 0.26
            ly = y0 + h * 0.22 + math.sin(a) * h * 0.14
            draw.ellipse([lx - w * 0.13, ly - h * 0.07, lx + w * 0.13, ly + h * 0.07], fill=(54, 74, 40, 255))
        draw.ellipse([cx - w * 0.10, y0 + h * 0.04, cx + w * 0.10, y0 + h * 0.18], fill=(70, 92, 48, 255))
        cv.pool(cx / W, (y0 + h * 0.35) / H, w / W * 0.8, h / H * 0.9,
                rgb("#8ea06a"), 0.10, 2.2)
    elif ident == "niche":
        cv.shadow((x0 - 4, y0 - 4, x1 + 6, y1 + 8), 0.45, 14.0)
        draw.rectangle([x0, y0, x1, y1], fill=(48, 34, 26, 255))
        draw.pieslice([x0 + 4, y0 + 4, x1 - 4, y0 + (y1 - y0) * 0.7], 180, 360, fill=(22, 16, 13, 255))
        draw.rectangle([x0 + 4, y0 + (y1 - y0) * 0.35, x1 - 4, y1 - 4], fill=(22, 16, 13, 255))
        draw.rectangle([x0 + 2, y1 - 12, x1 - 2, y1 - 4], fill=(92, 70, 50, 255))
        draw.ellipse([cx - 5, y0 + (y1 - y0) * 0.58, cx + 5, y0 + (y1 - y0) * 0.66], fill=(214, 160, 70, 255))
        cv.pool(cx / W, (y0 + h * 0.6) / H, w / W * 0.7, h / H * 0.8,
                rgb(pal["warm"]), 0.12, 2.0)
    elif ident == "shankha":
        draw.ellipse([x0, y0 + h * 0.15, x1, y1 - h * 0.10], fill=(214, 204, 182, 255))
        draw.ellipse([x0 + w * 0.18, y0 + h * 0.26, x1 - w * 0.18, y1 - h * 0.22], fill=(232, 224, 204, 255))
        for i in range(3):
            draw.arc([x0 + w * 0.28 + i * 3, y0 + h * 0.32 + i * 4, x1 - w * 0.26 - i * 3, y1 - h * 0.28 - i * 4],
                     200, 120, fill=(150, 140, 122, 150), width=2)
        draw.line([(x1 - w * 0.22, y0 + h * 0.18), (x1 - 2, y1 - h * 0.06)], fill=(178, 166, 142, 255), width=6)
        cv.pool(cx / W, (y0 + h * 0.5) / H, w / W * 0.7, h / H * 0.7,
                rgb("#d8d0b8"), 0.08, 2.4)
    elif ident == "tree":
        cv.shadow((x0 - 10, y1 - 26, x1 + 12, y1 + 20), 0.5, 26.0)
        draw.polygon([(cx - w * 0.16, y1), (cx - w * 0.07, y0 + h * 0.18),
                      (cx + w * 0.05, y0 + h * 0.16), (cx + w * 0.18, y1)], fill=(64, 48, 34, 255))
        # Solid crown under the blobs so the trunk's cut top never shows through.
        draw.ellipse([cx - w * 0.34, y0 + h * 0.02, cx + w * 0.34, y0 + h * 0.50], fill=(30, 48, 34, 255))
        for i in range(11):
            a = i * 0.62
            bx = cx + math.cos(a) * w * 0.30
            by = y0 + h * 0.18 + math.sin(a) * h * 0.16
            r = w * (0.18 + 0.04 * (i % 3))
            draw.ellipse([bx - r, by - r * 0.7, bx + r, by + r * 0.7], fill=(30, 48, 34, 255))
        for i in range(9):
            rx = cx - w * 0.24 + i * w * 0.06
            draw.line([(rx, y0 + h * 0.22), (rx + math.sin(i) * 6, y0 + h * 0.22 + h * 0.28)],
                      fill=(52, 58, 40, 170), width=2)
        cv.pool(cx / W, (y0 + h * 0.22) / H, w / W * 0.8, h / H * 0.45,
                rgb("#7f9466"), 0.10, 2.0)
    elif ident == "water":
        cv.vgrad((x0, y0, x1, y1), np.array(rgb("#2c4038")), np.array(rgb("#101c18")))
        ripples = 15
        for i in range(ripples):
            ry = y0 + (y1 - y0) * (i + 0.5) / ripples
            alpha = 26 + (i % 4) * 10
            draw.line([(x0 + w * 0.06, ry), (x1 - w * 0.06, ry + (i % 2) * 4)], fill=(168, 190, 172, alpha), width=2)
        draw.line([(x0 + w * 0.55, y0 + h * 0.2), (x0 + w * 0.5, y1 - h * 0.2)], fill=(212, 220, 196, 30), width=8)
        cv.pool((x0 + w * 0.55) / W, (y0 + h * 0.6) / H, w / W * 0.3, h / H * 0.5,
                rgb("#a8b8a0"), 0.10, 2.0)
    else:  # signs: a rope with hanging leaf bundles
        draw.line([(x0, y0 + h * 0.18), (x1, y0 + h * 0.26)], fill=(88, 70, 48, 255), width=3)
        for i in range(3):
            bx = x0 + w * (0.15 + i * 0.32)
            by = y0 + h * 0.24
            draw.line([(bx, by), (bx, by + h * 0.22)], fill=(88, 70, 48, 230), width=2)
            draw.ellipse([bx - w * 0.09, by + h * 0.16, bx + w * 0.09, by + h * 0.50], fill=(46, 62, 38, 255))
            draw.ellipse([bx - w * 0.05, by + h * 0.24, bx + w * 0.05, by + h * 0.44], fill=(66, 84, 48, 220))
    cv.over(layer)


def draw_generic_fixture(cv: Canvas, rect, pal) -> None:
    cv.shadow((rect[0] - 3, rect[1] - 3, rect[2] + 5, rect[3] + 6), 0.42, 12.0)
    box_prop(cv, rect, np.array(rgb(pal["trim"])), 0.86, 1.0, 1.12, detail="panel")


def draw_generic_furniture(cv: Canvas, rect, pal) -> None:
    cv.shadow((rect[0] - 8, rect[3] - 24, rect[2] + 10, rect[3] + 22), 0.55, 22.0)
    box_prop(cv, rect, np.array(rgb("#453a2d")), 0.96, 1.06, 1.18, detail="grain")


def draw_peephole(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    r = max(8, min(x1 - x0, y1 - y0) // 2)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4], fill=(70, 66, 56, 255))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(12, 14, 16, 255))
    draw.ellipse([cx - r * 0.4, cy - r * 0.4, cx + r * 0.4, cy + r * 0.4], fill=(4, 5, 6, 255))
    draw.arc([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], 200, 320, fill=(196, 196, 180, 90), width=2)
    cv.over(layer)


def draw_hardware(cv: Canvas, rect, pal, kind: str) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    if kind == "chain":
        for i in range(int((y1 - y0) / 12)):
            yy = y0 + i * 12
            draw.ellipse([(x0 + x1) // 2 - 5, yy, (x0 + x1) // 2 + 5, yy + 10],
                         outline=(168, 158, 128, 220), width=2)
    elif kind == "locks":
        for i in range(2):
            yy = y0 + i * (y1 - y0) // 2
            draw.rounded_rectangle([x0, yy, x1, yy + (y1 - y0) // 2 - 4], radius=4,
                                   fill=(140, 132, 108, 235))
            draw.ellipse([(x0 + x1) // 2 - 3, yy + 4, (x0 + x1) // 2 + 3, yy + 12], fill=(30, 28, 24, 255))
    else:
        draw.rounded_rectangle([x0, y0, x1, y1], radius=3, fill=(196, 166, 104, 245))
        draw.line([(x0 + 2, y0 + 2), (x1 - 2, y1 - 2)], fill=(240, 214, 158, 200), width=2)
    cv.over(layer)


def draw_phone(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cv.shadow((x0 - 4, y1 - 8, x1 + 8, y1 + 14), 0.5, 12.0)
    box_prop(cv, rect, np.array(rgb("#2e2c28")), 0.95, 1.05, 1.15, radius=5)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle([x0 + 4, y0 + 4, x1 - 4, y0 + (y1 - y0) * 0.42], radius=6, fill=(38, 36, 32, 255))
    for i in range(4):
        draw.line([(x0 + 8 + i * 3, y0 + 10), (x1 - 8 - i * 3, y0 + 10)],
                  fill=(120, 116, 100, 70), width=1)
    cv.over(layer)


def draw_photos_row(cv: Canvas, rect, pal, rng) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    count = 2 if (x1 - x0) > 90 else 1
    gap = 8
    for i in range(count):
        fx0 = x0 + i * ((x1 - x0 + gap) // count)
        fx1 = fx0 + (x1 - x0) // count - gap
        draw_photo(cv, (fx0, y0, fx1, y1), pal, rng)


def draw_drain(cv: Canvas, rect, pal) -> None:
    x0, y0, x1, y1 = [int(v) for v in rect]
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    rx, ry = (x1 - x0) // 2, max(4, (y1 - y0) // 4)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(22, 24, 23, 255))
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=(84, 88, 82, 255), width=3)
    for i in range(-2, 3):
        draw.line([(cx + i * rx * 0.3, cy - ry * 0.7), (cx + i * rx * 0.3, cy + ry * 0.7)],
                  fill=(58, 60, 56, 255), width=2)
    cv.over(layer)


def _rect(hotspot: dict):
    r = hotspot.get("rect", [0.4, 0.4, 0.1, 0.1])
    return (int(r[0] * W), int(r[1] * H), int((r[0] + r[2]) * W), int((r[1] + r[3]) * H))


# ---------------------------------------------------------------------------
# Room shells
# ---------------------------------------------------------------------------

def shell_interior(cv: Canvas, pal: dict, seed: int, horizon: float = 0.52) -> None:
    hy = int(H * horizon)
    wall_top = np.array(rgb(pal["ceiling"]))
    wall_mid = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, hy), wall_top * 1.1, wall_mid)
    plaster(cv, (0, 0, W, hy), wall_mid, seed)
    planks(cv, hy, np.array(rgb(pal["floor"])), seed + 4)
    # Side returns: a darker wedge each edge reads as the room's corners.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.polygon([(0, 0), (W * 0.11, hy * 0.28), (W * 0.11, H), (0, H)], fill=(0, 0, 0, 96))
    draw.polygon([(W, 0), (W * 0.89, hy * 0.28), (W * 0.89, H), (W, H)], fill=(0, 0, 0, 96))
    draw.line([(0, hy), (W, hy)], fill=(0, 0, 0, 70), width=3)
    cv.over(layer)
    skirting(cv, hy - 16, 16, np.array(rgb(pal["trim"])))


def shell_corridor(cv: Canvas, pal: dict, seed: int) -> None:
    """A wide, near-flat corridor wall.

    Room hotspots are authored on a flat plate, so the corridor keeps one wall
    plane the doors genuinely sit on. Depth comes from the receding floor, the
    ceiling soffit and the light pools rather than from a strong vanishing point
    that would leave the authored doorways floating in mid-air.
    """
    hy = int(H * 0.64)
    wall = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, hy), np.array(rgb(pal["ceiling"])), wall)
    plaster(cv, (0, 0, W, hy), wall, seed, strength=0.22)
    planks(cv, hy, np.array(rgb(pal["floor"])), seed + 4)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # Slight corner returns and a ceiling soffit keep it from reading as a card.
    draw.polygon([(0, 0), (W * 0.055, hy * 0.20), (W * 0.055, H), (0, H)], fill=(0, 0, 0, 88))
    draw.polygon([(W, 0), (W * 0.945, hy * 0.20), (W * 0.945, H), (W, H)], fill=(0, 0, 0, 88))
    draw.rectangle([0, 0, W, int(H * 0.055)], fill=(0, 0, 0, 66))
    draw.line([(0, hy), (W, hy)], fill=(0, 0, 0, 86), width=3)
    cv.over(layer)
    skirting(cv, hy - 18, 18, np.array(rgb(pal["trim"])))
    # Two ceiling battens, each leaving a soft pool on the wall behind.
    for cx in (0.30, 0.74):
        cv.vgrad((W * (cx - 0.055), H * 0.075, W * (cx + 0.055), H * 0.098),
                 np.array(rgb("#cdc4aa")), np.array(rgb("#8b8472")))
        cv.pool(cx, 0.30, 0.22, 0.34, rgb("#ffcf92"), 0.13, 2.2)


def shell_stair(cv: Canvas, pal: dict, seed: int) -> None:
    wall = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, H), wall * 0.55, wall * 0.30)
    plaster(cv, (0, 0, W, H), wall, seed)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # A column of steps climbing to the left, a handrail above them.
    for i in range(9):
        t = i / 9.0
        y = int(H * (0.86 - t * 0.62))
        x0 = int(W * (0.10 - t * 0.03))
        x1 = int(W * (0.52 - t * 0.16))
        draw.rectangle([x0, y, x1, y + int(H * 0.075)], fill=shade(wall, 0.55 + t * 0.25) + (255,))
        draw.line([(x0, y), (x1, y)], fill=(240, 226, 196, 26), width=2)
    draw.line([(W * 0.04, H * 0.80), (W * 0.40, H * 0.18)], fill=(52, 48, 40, 255), width=9)
    for i in range(9):
        t = i / 9.0
        draw.line([(W * (0.08 + t * 0.30), H * (0.80 - t * 0.62)),
                   (W * (0.08 + t * 0.30), H * (0.92 - t * 0.62))],
                  fill=(44, 40, 34, 220), width=4)
    cv.over(layer)
    cv.pool(0.5, 0.18, 0.30, 0.26, rgb("#9fb8c8"), 0.10, 2.0)


def shell_hall(cv: Canvas, pal: dict, seed: int) -> None:
    hy = int(H * 0.60)
    wall = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, hy), np.array(rgb(pal["ceiling"])), wall * 1.05)
    plaster(cv, (0, 0, W, hy), wall, seed)
    planks(cv, hy, np.array(rgb(pal["floor"])), seed + 2, vanishing_x=0.5)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    # Tall pilasters give the lobby its scale.
    for px in (W * 0.16, W * 0.50, W * 0.84):
        draw.rectangle([px - 22, 0, px + 22, hy], fill=(0, 0, 0, 54))
        draw.line([(px - 22, 0), (px - 22, hy)], fill=(236, 222, 190, 18), width=2)
    cv.over(layer)
    skirting(cv, hy - 22, 22, np.array(rgb(pal["trim"])))
    cv.pool(0.5, 0.16, 0.55, 0.28, rgb("#ffcf9a"), 0.12, 2.0)


def shell_utility(cv: Canvas, pal: dict, seed: int) -> None:
    hy = int(H * 0.62)
    wall = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, hy), np.array(rgb(pal["ceiling"])), wall)
    concrete(cv, (0, 0, W, hy), wall, seed)
    concrete(cv, (0, hy, W, H), np.array(rgb(pal["floor"])), seed + 2)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.line([(0, hy), (W, hy)], fill=(0, 0, 0, 110), width=4)
    cv.over(layer)
    # Cable trays overhead.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for i in range(3):
        y = int(H * (0.09 + i * 0.045))
        draw.line([(0, y), (W, y + 12)], fill=(48, 48, 42, 200), width=6)
    cv.over(layer)


def shell_shelves(cv: Canvas, pal: dict, seed: int) -> None:
    shell_utility(cv, pal, seed)
    # Narrow aisles read as depth.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.polygon([(W * 0.02, H * 0.18), (W * 0.14, H * 0.34), (W * 0.14, H), (W * 0.02, H)],
                 fill=(0, 0, 0, 78))
    draw.polygon([(W * 0.98, H * 0.18), (W * 0.86, H * 0.34), (W * 0.86, H), (W * 0.98, H)],
                 fill=(0, 0, 0, 78))
    cv.over(layer)


def shell_lift(cv: Canvas, pal: dict, seed: int) -> None:
    metal = np.array(rgb(pal["metal"]))
    cv.a[:] = metal * 0.55
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for i in range(0, W, 46):
        draw.line([(i, 0), (i, H)], fill=(0, 0, 0, 28), width=2)
    for j in range(0, H, 46):
        draw.line([(0, j), (W, j)], fill=(0, 0, 0, 18), width=1)
    # Floor and ceiling corners.
    draw.polygon([(0, H), (W * 0.5, H * 0.78), (W, H)], fill=(16, 18, 19, 255))
    draw.polygon([(0, 0), (W * 0.5, H * 0.12), (W, 0)], fill=(10, 11, 12, 255))
    cv.over(layer)
    concrete(cv, (0, 0, W, H), metal, seed)
    cv.pool(0.5, 0.12, 0.5, 0.3, rgb("#ffe3b4"), 0.16, 1.8)


def shell_sealed(cv: Canvas, pal: dict, seed: int) -> None:
    shell_interior(cv, pal, seed, horizon=0.54)
    # Dust sheets over the furniture.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rng = np.random.default_rng(seed + 3)
    for i in range(3):
        cx = W * (0.22 + i * 0.28)
        w = W * 0.14
        h = H * 0.28
        base = H * 0.86
        draw.polygon([(cx - w / 2, base), (cx - w * 0.36, base - h * 0.72),
                      (cx - w * 0.12, base - h), (cx + w * 0.16, base - h * 0.94),
                      (cx + w * 0.42, base - h * 0.6), (cx + w / 2, base)],
                     fill=(196, 190, 174, 92))
    cv.over(layer)


def shell_doorway(cv: Canvas, pal: dict, seed: int) -> None:
    hy = int(H * 0.58)
    wall = np.array(rgb(pal["wall"]))
    cv.vgrad((0, 0, W, hy), np.array(rgb(pal["ceiling"])), wall)
    plaster(cv, (0, 0, W, hy), wall, seed)
    planks(cv, hy, np.array(rgb(pal["floor"])), seed + 6)
    skirting(cv, hy - 18, 18, np.array(rgb(pal["trim"])))


def shell_office(cv: Canvas, pal: dict, seed: int) -> None:
    shell_interior(cv, pal, seed, horizon=0.58)
    # A low bank of monitors sits on the back wall in the composite.
    cv.pool(0.5, 0.42, 0.42, 0.30, rgb("#5f8f7a"), 0.14, 2.0)


# ---------------------------------------------------------------------------
# Ambient set dressing
# ---------------------------------------------------------------------------

def dress_room(cv: Canvas, room_id: str, pal: dict) -> None:
    """Fixed dressing that is not clickable: the building has to look lived in."""
    rng = Rng(stable_seed(room_id, 31))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    if room_id in ("plant_room", "basement_landing", "laundry"):
        # Pipe runs and cable trays following the wall.
        for i in range(3):
            y = int(H * (0.13 + i * 0.052))
            draw.line([(0, y), (W, y + 6)], fill=(66, 64, 56, 230), width=11 - i * 2)
            draw.line([(0, y - 3), (W, y + 3)], fill=(132, 128, 110, 70), width=2)
            for gx in range(60, W, 240):
                draw.line([(gx, y - 20), (gx, y + 24)], fill=(48, 46, 40, 220), width=5)
        # A wet floor catching the practical light.
        draw.ellipse([W * 0.30, H * 0.86, W * 0.68, H * 0.96], fill=(58, 74, 76, 60))
        draw.ellipse([W * 0.34, H * 0.87, W * 0.62, H * 0.94], fill=(96, 122, 126, 26))
    elif room_id in ("archive", "sealed_4a", "stair_5"):
        # Stacked boxes and dust sheets in the unused corners.
        for i in range(4):
            bx = W * (0.02 + i * 0.035) + rng.randint(0, 20)
            by = H * (0.74 - i * 0.02)
            draw.rectangle([bx, by, bx + W * 0.055, by + H * 0.12], fill=(62, 54, 40, 235))
            draw.line([(bx, by), (bx + W * 0.055, by)], fill=(128, 116, 92, 120), width=2)
    elif room_id in ("kitchen",):
        # Wall cabinet run and a tiled splashback.
        draw.rectangle([W * 0.02, H * 0.10, W * 0.30, H * 0.24], fill=(58, 54, 46, 255))
        for i in range(3):
            cx = W * (0.03 + i * 0.09)
            draw.rectangle([cx, H * 0.115, cx + W * 0.075, H * 0.232], outline=(24, 22, 18, 200), width=2)
        draw.rectangle([W * 0.66, H * 0.10, W * 0.97, H * 0.24], fill=(58, 54, 46, 255))
        for i in range(3):
            cx = W * (0.67 + i * 0.09)
            draw.rectangle([cx, H * 0.115, cx + W * 0.075, H * 0.232], outline=(24, 22, 18, 200), width=2)
    elif room_id in ("corridor", "landing", "night_landing", "front_door"):
        # A radiator under the wall and scuff marks at hand height.
        draw.rectangle([W * 0.30, H * 0.46, W * 0.38, H * 0.58], fill=(120, 116, 102, 210))
        for i in range(7):
            draw.line([(W * 0.302 + i * W * 0.011, H * 0.462), (W * 0.302 + i * W * 0.011, H * 0.578)],
                      fill=(80, 78, 68, 200), width=2)
        for i in range(16):
            sx = rng.randint(int(W * 0.02), int(W * 0.98))
            sy = rng.randint(int(H * 0.40), int(H * 0.58))
            draw.line([(sx, sy), (sx + rng.randint(4, 26), sy + rng.randint(-4, 4))],
                      fill=(30, 27, 23, 46), width=1)
    elif room_id in ("lobby",):
        # Reception mat and a rubber plant that has not been watered.
        draw.rectangle([W * 0.36, H * 0.90, W * 0.64, H * 0.96], fill=(44, 38, 32, 210))
        px = W * 0.905
        draw.polygon([(px - 26, H * 0.90), (px + 26, H * 0.90), (px + 18, H * 0.78), (px - 18, H * 0.78)],
                     fill=(54, 48, 40, 255))
        for i in range(9):
            a = -0.9 + i * 0.22
            draw.line([(px, H * 0.79), (px + math.sin(a) * 62, H * 0.79 - abs(math.cos(a)) * 96)],
                      fill=(40, 52, 40, 235), width=4)
    elif room_id in ("security_office",):
        draw.rectangle([W * 0.03, H * 0.10, W * 0.22, H * 0.30], fill=(44, 46, 42, 240))
        for i in range(4):
            draw.line([(W * 0.04, H * (0.14 + i * 0.04)), (W * 0.21, H * (0.14 + i * 0.04))],
                      fill=(88, 92, 84, 120), width=2)
    cv.over(layer)


# ---------------------------------------------------------------------------
# Room composition
# ---------------------------------------------------------------------------

def compose(room_id: str, data: dict) -> dict:
    pal_name = ROOM_PALETTE.get(room_id, "apartment")
    pal = PALETTES[pal_name]
    form = ROOM_FORM.get(room_id, "interior")
    base_pal = {k: (rgb(v) if isinstance(v, str) else v) for k, v in pal.items()}
    seed = stable_seed(room_id)
    rng = Rng(seed)

    cv = Canvas(seed)
    rng = Rng(seed)
    if form == "interior":
        shell_interior(cv, base_pal, seed, horizon=0.54 if room_id != "bathroom" else 0.58)
    elif form == "corridor":
        shell_corridor(cv, base_pal, seed)
    elif form == "stair":
        shell_stair(cv, base_pal, seed)
    elif form == "hall":
        shell_hall(cv, base_pal, seed)
    elif form == "utility":
        shell_utility(cv, base_pal, seed)
    elif form == "shelves":
        shell_shelves(cv, base_pal, seed)
    elif form == "lift":
        shell_lift(cv, base_pal, seed)
    elif form == "sealed":
        shell_sealed(cv, base_pal, seed)
    elif form == "doorway":
        shell_doorway(cv, base_pal, seed)
    elif form == "office":
        shell_office(cv, base_pal, seed)
    else:
        shell_interior(cv, base_pal, seed)

    # Practical light. Rooms with rain get a colder key from the window side.
    weather = str(data.get("weather", ""))
    if weather == "rain":
        cv.pool(0.22, 0.32, 0.34, 0.42, rgb("#3f6f92"), 0.16, 1.8)
    if room_id in ("kitchen", "bathroom"):
        cv.pool(0.5, 0.10, 0.40, 0.22, rgb("#ffd9a0"), 0.18, 2.0)
    if room_id == "archive":
        cv.pool(0.68, 0.32, 0.30, 0.30, rgb("#ffb166"), 0.22, 2.0)
    if room_id == "security_office":
        cv.pool(0.5, 0.45, 0.46, 0.34, rgb("#59a48a"), 0.16, 2.0)

    dress_room(cv, room_id, base_pal)

    for hotspot in data.get("hotspots", []):
        draw_object(cv, hotspot, base_pal, rng)

    # A single distant figure in the two rooms where the story wants one.
    if room_id in ("corridor", "stair_5"):
        draw_figure(cv, (W * 0.60, H * 0.30, W * 0.66, H * 0.74), base_pal, alpha=52)

    # Dust in the key light.
    dust = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ddraw = ImageDraw.Draw(dust)
    for _ in range(210):
        dx = int(rng.integers(0, W))
        dy = int(rng.integers(0, H))
        size = int(rng.integers(1, 3))
        alpha = int(rng.integers(10, 40))
        ddraw.ellipse([dx, dy, dx + size, dy + size], fill=(236, 228, 208, alpha))
    cv.over(dust)

    cv.grade(lift=0.014, contrast=1.07, warmth=np.array([1.03, 1.0, 0.95], dtype=np.float32))
    return {"canvas": cv, "palette": base_pal}


def layer_mid(room_id: str, data: dict, pal: dict) -> Image.Image:
    """Furniture and floor-standing objects, on transparency, for parallax."""
    seed = stable_seed(room_id, 1)
    rng = Rng(seed)
    cv = Canvas(seed)
    for hotspot in data.get("hotspots", []):
        rect = _rect(hotspot)
        if (rect[1] + rect[3]) * 0.5 > H * 0.55:
            draw_object(cv, hotspot, pal, rng)
    if room_id in ("corridor", "stair_5"):
        draw_figure(cv, (W * 0.60, H * 0.30, W * 0.66, H * 0.74), pal, alpha=52)
    return Image.fromarray((np.clip(cv.a, 0, 1) * 255).astype(np.uint8), mode="RGB").convert("RGBA")


def layer_fore(room_id: str, pal: dict) -> Image.Image:
    """Near-camera occluders and dust, on transparency."""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    rng = Rng(stable_seed(room_id, 9973))
    if room_id in ("corridor", "night_landing", "stair_5"):
        # A doorway frame the camera is peering through.
        draw.rectangle([0, 0, int(W * 0.045), H], fill=(4, 5, 6, 200))
        draw.rectangle([int(W * 0.955), 0, W, H], fill=(4, 5, 6, 200))
        draw.rectangle([0, 0, W, int(H * 0.035)], fill=(4, 5, 6, 180))
    else:
        # A soft, near vignette so the frame edge feels like a lens, not a UI.
        for i in range(26):
            inset = i * 3
            draw.rectangle([inset, inset, W - inset, H - inset], outline=(0, 0, 0, 9))
    for _ in range(130):
        dx = int(rng.integers(0, W))
        dy = int(rng.integers(0, H))
        r = int(rng.integers(1, 4))
        draw.ellipse([dx, dy, dx + r, dy + r], fill=(222, 216, 200, int(rng.integers(8, 26))))
    return layer


def render_room(room_id: str, data: dict) -> None:
    layered = isinstance(data.get("layers"), dict) and bool(data.get("layers"))
    result = compose(room_id, data)
    cv: Canvas = result["canvas"]
    pal = result["palette"]
    composite = cv.finish()
    composite.save(OUT_DIR / f"{room_id}.png", optimize=True)
    if layered:
        mid = layer_mid(room_id, data, pal)
        mid.save(OUT_DIR / f"{room_id}_mid.png", optimize=True)
        fore = layer_fore(room_id, pal)
        fore.save(OUT_DIR / f"{room_id}_fore.png", optimize=True)
        # The back plate is the composite minus the mid layer: redraw the shell
        # without furniture so the mid layer can parallax over it.
        shell_only = Canvas(cv.seed)
        form = ROOM_FORM.get(room_id, "interior")
        if form == "interior":
            shell_interior(shell_only, pal, cv.seed, 0.54)
        elif form == "corridor":
            shell_corridor(shell_only, pal, cv.seed)
        elif form == "stair":
            shell_stair(shell_only, pal, cv.seed)
        elif form == "hall":
            shell_hall(shell_only, pal, cv.seed)
        elif form == "utility":
            shell_utility(shell_only, pal, cv.seed)
        elif form == "shelves":
            shell_shelves(shell_only, pal, cv.seed)
        elif form == "lift":
            shell_lift(shell_only, pal, cv.seed)
        elif form == "sealed":
            shell_sealed(shell_only, pal, cv.seed)
        elif form == "doorway":
            shell_doorway(shell_only, pal, cv.seed)
        elif form == "office":
            shell_office(shell_only, pal, cv.seed)
        for hotspot in data.get("hotspots", []):
            rect = _rect(hotspot)
            if (rect[1] + rect[3]) * 0.5 <= H * 0.55:
                draw_object(shell_only, hotspot, pal, Rng(cv.seed + 11))
        shell_only.grade(lift=0.014, contrast=1.07, warmth=np.array([1.03, 1.0, 0.95], dtype=np.float32))
        shell_only.finish().save(OUT_DIR / f"{room_id}_back.png", optimize=True)
    print(f"  rendered {room_id:16s} form={ROOM_FORM.get(room_id, 'interior'):9s} layered={layered}")


def main() -> int:
    data = json.loads(ROOMS_JSON.read_text(encoding="utf-8"))
    rooms = data.get("rooms", {})
    wanted = sys.argv[1:]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print(f"cinematic art: {len(rooms)} rooms -> {OUT_DIR}")
    for room_id, room in rooms.items():
        if wanted and room_id not in wanted:
            continue
        render_room(room_id, room)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
