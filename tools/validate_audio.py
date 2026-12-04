#!/usr/bin/env python3
"""Validate every WAV asset shipped with the game.

Checks format (44.1 kHz, 16-bit PCM, mono or stereo), silence, clipping, DC
offset, and the seam between the first and last frames of looping ambience.
Writes a machine-readable report and exits non-zero if any file fails.

Usage:
    python3 tools/validate_audio.py --root . --out artifacts/qa/audio.json
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import sys
import wave
from array import array
from pathlib import Path

TARGET_RATE = 44100
TARGET_WIDTH = 2
MAX_PEAK = 0.999
MIN_PEAK = 0.01
MAX_DC = 0.02
MIN_SECONDS = 0.05
LOOP_SEAM_LIMIT = 0.35
LOOP_HINTS = ("ambience", "loop", "drone", "hum", "rain")


def read_import_loop(path: Path) -> bool | None:
    """Return the loop_mode recorded by Godot's importer, if present."""
    import_path = path.with_suffix(path.suffix + ".import")
    if not import_path.exists():
        return None
    for line in import_path.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = line.strip()
        if stripped.endswith("loop_mode=0") or stripped.endswith("loop_mode=1") or stripped.endswith("loop_mode=2"):
            return not stripped.endswith("loop_mode=0")
    return None


def analyse(path: Path, root: Path) -> dict:
    result: dict = {"file": str(path.relative_to(root)), "ok": False, "errors": []}
    try:
        with wave.open(str(path), "rb") as handle:
            channels = handle.getnchannels()
            width = handle.getsampwidth()
            rate = handle.getframerate()
            frames = handle.getnframes()
            raw = handle.readframes(frames)
    except (wave.Error, EOFError, OSError) as error:
        result["errors"].append(f"unreadable WAV: {error}")
        return result

    result.update(
        {
            "channels": channels,
            "sample_width": width,
            "sample_rate": rate,
            "frames": frames,
            "seconds": round(frames / rate, 3) if rate else 0.0,
        }
    )
    if rate != TARGET_RATE:
        result["errors"].append(f"sample rate {rate} != {TARGET_RATE}")
    if width != TARGET_WIDTH:
        result["errors"].append(f"sample width {width} != {TARGET_WIDTH} bytes")
    if channels not in (1, 2):
        result["errors"].append(f"unsupported channel count {channels}")
    if frames == 0 or result["seconds"] < MIN_SECONDS:
        result["errors"].append(f"too short: {result['seconds']}s")
        return result
    if width != 2:
        return result

    samples = array("h")
    samples.frombytes(raw[: len(raw) - (len(raw) % 2)])
    if sys.byteorder == "big":
        samples.byteswap()

    peak = 0
    total = 0.0
    total_sq = 0.0
    clipped = 0
    count = len(samples)
    for value in samples:
        magnitude = abs(value)
        if magnitude > peak:
            peak = magnitude
        if magnitude >= 32767:
            clipped += 1
        scaled = value / 32768.0
        total += scaled
        total_sq += scaled * scaled

    peak_norm = peak / 32768.0
    dc = abs(total / count) if count else 0.0
    rms = math.sqrt(total_sq / count) if count else 0.0
    result.update(
        {
            "peak": round(peak_norm, 4),
            "rms": round(rms, 4),
            "dc_offset": round(dc, 5),
            "clipped_samples": clipped,
        }
    )
    if peak_norm > MAX_PEAK:
        result["errors"].append(f"clipping: peak {peak_norm:.4f} > {MAX_PEAK}")
    if peak_norm < MIN_PEAK:
        result["errors"].append(f"effectively silent: peak {peak_norm:.4f}")
    if dc > MAX_DC:
        result["errors"].append(f"DC offset {dc:.4f} > {MAX_DC}")

    looping = read_import_loop(path)
    if looping is None and any(hint in path.stem.lower() for hint in LOOP_HINTS):
        looping = True
    result["looping"] = bool(looping)
    if looping and count > channels * 32:
        # A loop is seamless when the last frame sits next to the first frame,
        # not when the two ends of the file are similar. Compare the jump across
        # the seam with the file's own frame-to-frame motion so a noisy ambience
        # bed is not failed for being noisy.
        jump = 0.0
        for channel in range(channels):
            difference = (samples[-channels + channel] - samples[channel]) / 32768.0
            jump += difference * difference
        jump = math.sqrt(jump / channels)
        typical = 0.0
        pairs = min(count - 1, 20000)
        for index in range(1, pairs + 1):
            difference = (samples[index] - samples[index - 1]) / 32768.0
            typical += difference * difference
        typical = math.sqrt(typical / pairs) if pairs else 0.0
        limit = max(0.05, typical * 4.0)
        result["loop_seam_jump"] = round(jump, 4)
        result["loop_typical_step"] = round(typical, 4)
        if jump > limit:
            result["errors"].append(
                f"loop seam discontinuity: jump {jump:.4f} > {limit:.4f} (typical step {typical:.4f})"
            )

    result["ok"] = not result["errors"]
    return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=".", help="project root")
    parser.add_argument("--out", default="", help="JSON report path")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    assets = root / "assets" / "audio"
    files = sorted(assets.rglob("*.wav")) if assets.exists() else []
    results = [analyse(path, root) for path in files]
    by_bus: dict = {}
    for item in results:
        stem = Path(item["file"]).stem
        by_bus[stem] = item.get("peak", 0.0)

    report = {
        "files": len(results),
        "failed": sum(1 for item in results if not item["ok"]),
        "target_rate": TARGET_RATE,
        "clipping_limit": MAX_PEAK,
        "results": results,
    }
    if args.out:
        out = Path(args.out)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(report, indent=2), encoding="utf-8")

    print(f"audio: {report['files']} files, {report['failed']} failed")
    for item in results:
        if not item["ok"]:
            print(f"  FAIL {item['file']}: {'; '.join(item['errors'])}")
    highest = max((item.get("peak", 0.0) for item in results), default=0.0)
    print(f"audio: highest peak {highest:.3f}")
    return 0 if report["failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
