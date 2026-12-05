#!/usr/bin/env python3
"""Validate Lok Kotha audio assets, references and narration coverage.

Usage:
    python3 tools/validate_audio.py --root . --out artifacts/qa/audio.json

Exits non-zero when any validation fails.
"""
import argparse
import json
import os
import re
import struct
import sys
import wave
from pathlib import Path

import array
import sys


AUDIO_EXTS = {".wav", ".ogg"}
REF_RE = re.compile(r"res://[A-Za-z0-9_./\\-]+\.(?:wav|ogg|mp3|tres)")


def res_to_fs(root: Path, ref: str) -> Path:
    return root / ref[len("res://"):]


def _decode_pcm(raw: bytes, sampwidth: int):
    """Decode little-endian PCM bytes to a flat list of float samples."""
    if sampwidth == 1:
        return [(value - 128) / 128.0 for value in raw]
    if sampwidth == 2:
        if len(raw) % 2:
            return None
        values = array.array("h")
        values.frombytes(raw)
        if sys.byteorder != "little":
            values.byteswap()
        return [value / 32768.0 for value in values]
    if sampwidth == 3:
        if len(raw) % 3:
            return None
        out = []
        for i in range(0, len(raw), 3):
            value = raw[i] | (raw[i + 1] << 8) | (raw[i + 2] << 16)
            if value >= 0x800000:
                value -= 0x1000000
            out.append(value / 8388608.0)
        return out
    if sampwidth == 4:
        if len(raw) % 4:
            return None
        values = array.array("i")
        values.frombytes(raw)
        if sys.byteorder != "little":
            values.byteswap()
        return [value / 2147483648.0 for value in values]
    return None


def validate_wav(path: Path, root: Path) -> list[str]:
    errors = []
    rel = str(path.relative_to(root)) if path.is_absolute() else str(path)
    try:
        with wave.open(str(path), "rb") as w:
            nchannels = w.getnchannels()
            sampwidth = w.getsampwidth()
            framerate = w.getframerate()
            nframes = w.getnframes()
            comptype = w.getcomptype()
            raw = w.readframes(nframes)
    except Exception as e:
        return [f"{rel}: cannot read WAV ({e})"]

    if comptype != "NONE":
        errors.append(f"{rel}: compressed WAV not allowed (comptype={comptype})")
    if sampwidth not in (1, 2, 3, 4):
        errors.append(f"{rel}: unsupported sample width {sampwidth}")
    if nchannels < 1 or nchannels > 2:
        errors.append(f"{rel}: channel count {nchannels} out of range")
    if framerate < 8000 or framerate > 192000:
        errors.append(f"{rel}: sample rate {framerate} out of range")
    if nframes <= 0:
        errors.append(f"{rel}: empty audio (0 frames)")
        return errors
    duration = nframes / float(framerate)
    if duration <= 0.0 or duration > 180.0:
        errors.append(f"{rel}: duration {duration:.3f}s out of range")

    samples = _decode_pcm(raw, sampwidth)
    if samples is None:
        errors.append(f"{rel}: truncated or invalid PCM data")
        return errors
    if not samples:
        errors.append(f"{rel}: no decodable samples")
        return errors
    peak = max(abs(value) for value in samples)
    rms = (sum(value * value for value in samples) / len(samples)) ** 0.5
    dc = sum(samples) / len(samples)

    if peak < 1e-5:
        errors.append(f"{rel}: silent file (peak={peak:.2e})")
    if peak >= 0.999:
        errors.append(f"{rel}: clipping detected (peak={peak:.4f})")
    if abs(dc) > 0.02:
        errors.append(f"{rel}: DC offset too high ({dc:.4f})")
    if rms < 1e-4:
        errors.append(f"{rel}: RMS too low ({rms:.2e})")

    # invalid loop check: if filename suggests loop, ensure duration reasonable
    name = path.name.lower()
    if "loop" in name and duration < 0.5:
        errors.append(f"{rel}: loop file too short ({duration:.3f}s)")

    return errors


def collect_audio_files(root: Path) -> list[Path]:
    audio_dir = root / "assets" / "audio"
    if not audio_dir.exists():
        return []
    out = []
    for p in audio_dir.rglob("*"):
        if p.is_file() and p.suffix.lower() in AUDIO_EXTS:
            out.append(p)
    return sorted(out)


def check_missing_references(root: Path) -> list[str]:
    errors = []
    scan_exts = {".gd", ".json", ".tscn", ".tres", ".cfg"}
    refs = set()
    for p in root.rglob("*"):
        if not p.is_file() or p.suffix.lower() not in scan_exts:
            continue
        # skip .godot cache
        if ".godot" in p.parts:
            continue
        try:
            text = p.read_text(encoding="utf-8", errors="ignore")
        except Exception:
            continue
        for m in REF_RE.finditer(text):
            refs.add(m.group(0))
    for ref in sorted(refs):
        fs = res_to_fs(root, ref)
        if not fs.exists():
            errors.append(f"missing referenced audio/resource: {ref}")
    return errors


def check_narration(root: Path) -> list[str]:
    errors = []
    for narr_path in sorted((root / "data").rglob("narration.json")) if (root / "data").exists() else []:
        try:
            data = json.loads(narr_path.read_text(encoding="utf-8"))
        except Exception as e:
            errors.append(f"{narr_path}: invalid JSON ({e})")
            continue
        if not isinstance(data, dict):
            errors.append(f"{narr_path}: not an object")
            continue
        lines = data.get("lines", {})
        if not isinstance(lines, dict):
            errors.append(f"{narr_path}: lines not object")
            continue
        status = data.get("voice_status", "")
        # count expected voiced lines
        voiced = 0
        total = len(lines)
        for line_id, entry in lines.items():
            if not isinstance(entry, dict):
                errors.append(f"{narr_path}: {line_id} not object")
                continue
            text = entry.get("text", {})
            if not isinstance(text, dict) or not text.get("bn") or not text.get("en"):
                errors.append(f"{narr_path}: {line_id} missing bilingual text")
            audio = entry.get("audio", {})
            if isinstance(audio, dict):
                for lang, p in audio.items():
                    if p:
                        fs = res_to_fs(root, p)
                        if not fs.exists():
                            errors.append(f"{narr_path}: {line_id} missing audio file {p}")
                        else:
                            voiced += 1 if lang == "bn" else 0
        if status == "voiced":
            # require all lines have bn voice
            missing_voice = 0
            for line_id, entry in lines.items():
                audio = entry.get("audio", {}) if isinstance(entry, dict) else {}
                if not (isinstance(audio, dict) and audio.get("bn")):
                    missing_voice += 1
            if missing_voice:
                errors.append(f"{narr_path}: voice_status voiced but {missing_voice} lines lack bn audio")
        # narration coverage report
        bn_voiced = sum(1 for e in lines.values() if isinstance(e, dict) and isinstance(e.get("audio"), dict) and e["audio"].get("bn"))
        if total > 0 and status == "voiced" and bn_voiced != total:
            errors.append(f"{narr_path}: bn voice coverage {bn_voiced}/{total}")
    return errors


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()
    root = Path(args.root).resolve()

    all_errors = []
    file_results = []

    for wav in collect_audio_files(root):
        errs = validate_wav(wav, root)
        rel = str(wav.relative_to(root))
        file_results.append({"file": rel, "errors": errs})
        all_errors.extend(errs)

    ref_errors = check_missing_references(root)
    all_errors.extend(ref_errors)

    narr_errors = check_narration(root)
    all_errors.extend(narr_errors)

    report = {
        "root": str(root),
        "audio_files": len(file_results),
        "errors": all_errors,
        "error_count": len(all_errors),
        "files": file_results,
        "reference_errors": ref_errors,
        "narration_errors": narr_errors,
        "passed": len(all_errors) == 0,
    }

    if args.out:
        out_path = Path(args.out)
        if not out_path.is_absolute():
            out_path = root / out_path
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"Audio validation: {len(file_results)} files, {len(all_errors)} errors")
    if all_errors:
        for e in all_errors[:50]:
            print("  FAIL:", e)
        sys.exit(1)
    print("  PASS")
    sys.exit(0)


if __name__ == "__main__":
    main()