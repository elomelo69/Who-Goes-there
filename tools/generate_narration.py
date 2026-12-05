#!/usr/bin/env python3
"""Generate Bengali narration WAVs for Lok Kotha.

Usage:
    python tools/generate_narration.py --episode folk_01 --language bn

The Piper voice model is expected under --model-dir. It is intentionally kept
outside the exported game and outside git.
"""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STORY_DIR = ROOT / "data" / "lokkotha" / "stories"
AUDIO_ROOT = ROOT / "assets" / "audio" / "narration"

DEFAULT_MODEL_DIR = ROOT / "builds" / "tmp" / "piper"
DEFAULT_VOICE = "bn_BD-google-medium"


def load_episode(episode_id):
    path = STORY_DIR / episode_id / "narration.json"
    with path.open("r", encoding="utf-8") as f:
        return path, json.load(f)


def generate_one(model_dir, voice, text, output, length_scale, sentence_silence, speaker):
    model = model_dir / f"{voice}.onnx"
    config = model_dir / f"{voice}.onnx.json"
    if not model.exists() or not config.exists():
        raise FileNotFoundError(f"Piper model not found: {model}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.with_suffix(".txt").open("w", encoding="utf-8") as f:
        f.write(text.strip() + "\n")
    cmd = [
        sys.executable, "-m", "piper",
        "-m", str(model),
        "-c", str(config),
        "-f", str(output),
        "-i", str(output.with_suffix(".txt")),
        "--length-scale", str(length_scale),
        "--sentence-silence", str(sentence_silence),
        "-s", str(speaker),
    ]
    subprocess.run(cmd, check=True)
    output.with_suffix(".txt").unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--episode", default="folk_01")
    parser.add_argument("--language", default="bn", choices=["bn", "en"])
    parser.add_argument("--model-dir", type=Path, default=DEFAULT_MODEL_DIR)
    parser.add_argument("--voice", default=DEFAULT_VOICE)
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--length-scale", type=float, default=1.05)
    parser.add_argument("--sentence-silence", type=float, default=0.35)
    parser.add_argument("--speaker", type=int, default=0)
    args = parser.parse_args()

    path, data = load_episode(args.episode)
    lines = data.get("lines", {})
    out_dir = AUDIO_ROOT / args.language / args.episode if False else AUDIO_ROOT / args.language
    # keep a flat per-language directory for res:// paths
    out_dir = AUDIO_ROOT / args.language
    generated = 0
    skipped = 0
    missing = []
    for line_id, entry in lines.items():
        text = (entry.get("text") or {}).get(args.language, "")
        if not text.strip():
            missing.append(line_id)
            continue
        rel = f"res://assets/audio/narration/{args.language}/{line_id}.wav"
        output = ROOT / "assets" / "audio" / "narration" / args.language / f"{line_id}.wav"
        if output.exists() and not args.force:
            entry.setdefault("audio", {})[args.language] = rel
            skipped += 1
            continue
        generate_one(args.model_dir, args.voice, text, output,
                     args.length_scale, args.sentence_silence, args.speaker)
        entry.setdefault("audio", {})[args.language] = rel
        generated += 1
        print(f"generated {line_id} -> {output}")

    data["voice_status"] = "voiced" if any((e.get("audio", {}).get(args.language) for e in lines.values())) else data.get("voice_status", "unvoiced")
    with path.open("w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent="\t")
        f.write("\n")
    print(f"episode={args.episode} language={args.language} generated={generated} skipped={skipped} missing_text={len(missing)}")
    if missing:
        print("missing text:", missing)


if __name__ == "__main__":
    main()
