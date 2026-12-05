#!/usr/bin/env python3
"""Generate the two Phase R3 assets that are not room plates: the historical
photograph plate and the bamboo cue. Both are original synthetic work."""
from __future__ import annotations

import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import generate_audio as ga  # noqa: E402


def memory_plate() -> None:
    source = ROOT / "assets/textures/rooms/shak_angin.png"
    if not source.exists():
        raise SystemExit("missing courtyard plate")
    image = Image.open(source).convert("RGB")
    width, height = image.size
    grey = ImageOps.autocontrast(image.convert("L"), cutoff=1)
    # Warm silver-gelatin: lifted midtones so the room stays readable.
    grey = grey.point(lambda v: int(42 + v * 0.80))
    warm = Image.merge("RGB", (grey, grey.point(lambda v: int(v * 0.88)), grey.point(lambda v: int(v * 0.72))))
    grain = Image.effect_noise((width, height), 14).convert("L")
    warm = Image.blend(warm, Image.merge("RGB", (grain, grain, grain)), 0.04)
    vignette = Image.new("L", (width, height), 0)
    draw = ImageDraw.Draw(vignette)
    draw.ellipse(
        (-width * 0.12, -height * 0.22, width * 1.12, height * 1.24),
        fill=255,
    )
    vignette = vignette.filter(ImageFilter.GaussianBlur(100))
    dark = Image.new("RGB", (width, height), (26, 20, 15))
    warm = Image.composite(warm, dark, vignette)
    # Two soft vertical folds, as if the print had been kept folded.
    overlay = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    fold = ImageDraw.Draw(overlay)
    for x in (int(width * 0.34), int(width * 0.67)):
        fold.line([(x, 0), (x + 6, height)], fill=(240, 226, 198, 26), width=3)
        fold.line([(x + 7, 0), (x + 13, height)], fill=(20, 16, 12, 30), width=4)
    warm = Image.alpha_composite(warm.convert("RGBA"), overlay).convert("RGB")
    warm = warm.filter(ImageFilter.GaussianBlur(0.6))
    out = ROOT / "assets/textures/memories"
    out.mkdir(parents=True, exist_ok=True)
    warm.save(out / "shak_angin_past.png", optimize=True)
    print("memory plate:", (out / "shak_angin_past.png").relative_to(ROOT))


def bamboo_cue() -> None:
    ga.write("sfx/bamboo_creak.wav", ga.door_creak(seed=77, dur=3.1), peak=0.5, stereo_spread=0.01)


if __name__ == "__main__":
    random.seed(7)
    np.random.seed(7)
    memory_plate()
    bamboo_cue()
