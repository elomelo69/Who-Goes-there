#!/usr/bin/env python3
"""WHO GOES THERE? - original audio synthesis.

All ambience, SFX and UI sounds in assets/audio are synthesized from noise and
oscillators here. No external samples are used, so the entire soundtrack is
original project work (CC0 for the soundtrack, see ASSET_LICENSES.md).

Usage:  python3 tools/generate_audio.py
"""

import math
import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100


# ---------------------------------------------------------------------------
# DSP utils
# ---------------------------------------------------------------------------

def time_axis(dur):
    return np.arange(int(SR * dur), dtype=np.float64) / SR


def rng(seed):
    return np.random.default_rng(seed)


def white(dur, seed):
    return rng(seed).normal(0, 1, int(SR * dur))


def pink(dur, seed):
    """Cheap pink-ish noise via FFT spectral tilt."""
    x = white(dur, seed)
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    f[0] = 1.0
    spec /= np.sqrt(f)
    y = np.fft.irfft(spec, n)
    return y / (np.max(np.abs(y)) + 1e-9)


def bandpass(x, lo, hi, soft=0.25):
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    gain = np.ones_like(f)
    if lo > 0:
        gain *= 1.0 / (1.0 + (lo / np.maximum(f, 1e-6)) ** (4 * soft + 2))
    if hi < SR / 2:
        gain *= 1.0 / (1.0 + (f / hi) ** (4 * soft + 2))
    return np.fft.irfft(spec * gain, n)


def lowpass(x, cutoff, order=2):
    return bandpass(x, 0, cutoff, soft=order)


def highpass(x, cutoff, order=2):
    return bandpass(x, cutoff, SR / 2 * 0.98, soft=order)


def decay_env(n, attack=0.002, tau=0.2, sr=SR):
    t = np.arange(n) / sr
    a = np.clip(t / max(attack, 1e-5), 0, 1)
    return a * np.exp(-t / max(tau, 1e-5))


def fade(x, fade_in=0.01, fade_out=0.05):
    n = len(x)
    fi = min(int(SR * fade_in), n // 2)
    fo = min(int(SR * fade_out), n // 2)
    if fi > 0:
        x[:fi] *= np.linspace(0, 1, fi)
    if fo > 0:
        x[-fo:] *= np.linspace(1, 0, fo)
    return x


def loopify(x, fade_s=1.5):
    """Crossfade the tail into the head for a seamless ambience loop."""
    n = int(SR * fade_s)
    if n * 2 >= len(x):
        return x
    head = x[:n].copy()
    tail = x[-n:].copy()
    ramp = np.linspace(0, 1, n)
    x = x[:-n].copy()
    x[:n] = head * ramp + tail * (1 - ramp)
    return x


def reverb(x, decay=0.45, mix=0.22, seed=5):
    n = len(x)
    ir_len = int(SR * decay)
    ir = rng(seed).normal(0, 1, ir_len) * np.exp(-np.arange(ir_len) / (SR * decay * 0.32))
    ir = lowpass(ir, 5000)
    ir /= np.max(np.abs(ir)) + 1e-9
    wet = np.fft.irfft(np.fft.rfft(x, n + ir_len) * np.fft.rfft(ir, n + ir_len))
    wet = wet[:n]
    wet /= (np.max(np.abs(wet)) + 1e-9)
    return x * (1 - mix) + wet * mix


def tone(freq, dur, amp=0.5, partials=((1, 1.0),), detune=0.0, tau=None):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for mult, level in partials:
        out += level * np.sin(2 * np.pi * (freq * mult + detune) * t)
    env = decay_env(len(t), attack=0.01, tau=tau if tau else dur * 0.6)
    return out * env * amp


def normalize(x, peak=0.8):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def write(name, x, peak=0.8, stereo_spread=0.0, seed=0):
    x = normalize(np.nan_to_num(x), peak)
    if stereo_spread > 0:
        delay = int(SR * stereo_spread)
        left = x
        right = np.copy(x)
        right[delay:] = x[:-delay] if delay else x
        right[:delay] = 0
        data = np.stack([left, right], axis=1)
    else:
        data = np.stack([x, x], axis=1)
    pcm = np.clip(data * 32767, -32768, 32767).astype("<i2")
    path = os.path.join(ROOT, "assets", "audio", name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    print("audio", name, round(os.path.getsize(path) / 1024), "KB")


# ---------------------------------------------------------------------------
# Ambience
# ---------------------------------------------------------------------------

def room_drone(dur=22.0, seed=1):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(41.2, 0.22), (55.0, 0.18), (82.4, 0.10), (110.0, 0.06), (164.8, 0.035)]:
        lfo = 0.7 + 0.3 * np.sin(2 * np.pi * (0.037 + f * 0.0002) * t + f)
        out += a * lfo * np.sin(2 * np.pi * f * t)
    air = bandpass(pink(dur, seed), 120, 2400) * 0.09
    out += air
    # distant structural creaks every few seconds
    for k, at in enumerate([3.1, 7.8, 13.4, 18.9]):
        idx = int(at * SR)
        seg = bandpass(white(1.2, seed + k), 180, 900) * decay_env(int(1.2 * SR), 0.05, 0.35)
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx] * 0.075
    out = reverb(out, decay=1.4, mix=0.3, seed=seed + 11)
    return loopify(out, 2.0)


def menu_drone(dur=26.0, seed=4):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(27.5, 0.26), (36.7, 0.14), (55.0, 0.09), (73.4, 0.05)]:
        out += a * (0.65 + 0.35 * np.sin(2 * np.pi * 0.021 * t + f)) * np.sin(2 * np.pi * f * t)
    hiss = bandpass(pink(dur, seed), 200, 3200) * (0.05 + 0.02 * np.sin(2 * np.pi * 0.013 * t))
    out += hiss
    # a very slow, almost-melodic pulse
    note_times = [2.4, 6.0, 9.7, 14.2, 17.9, 22.3]
    notes = [110.0, 130.8, 98.0, 146.8, 123.5, 87.3]
    for at, f in zip(note_times, notes):
        seg = tone(f, 3.2, 0.075, partials=((1, 1), (2, 0.25), (3, 0.1)), tau=1.2)
        idx = int(at * SR)
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx]
    out = reverb(out, decay=1.6, mix=0.38, seed=seed + 2)
    return loopify(out, 2.5)


def rain_loop(dur=18.0, seed=7):
    base = bandpass(white(dur, seed), 400, 7500) * 0.30
    body = lowpass(pink(dur, seed + 1), 700) * 0.18
    out = base + body
    # droplets
    for i in range(int(dur * 8)):
        at = float(rng(seed + i).uniform(0, dur - 0.2))
        f = float(rng(500 + i).uniform(1200, 4200))
        seg = tone(f, 0.09, 0.05, tau=0.025)
        idx = int(at * SR)
        out[idx: idx + len(seg)] += seg[: max(0, len(out) - idx)]
    # slow gusts
    t = time_axis(dur)
    out *= 0.85 + 0.15 * np.sin(2 * np.pi * 0.055 * t)
    return loopify(out, 2.0)


def wind_loop(dur=20.0, seed=9):
    t = time_axis(dur)
    out = bandpass(white(dur, seed), 180, 1400) * (0.18 + 0.08 * np.sin(2 * np.pi * 0.045 * t))
    out += lowpass(white(dur, seed + 3), 220) * 0.10
    return loopify(out, 2.5)


def fridge_hum(dur=8.0, seed=12):
    t = time_axis(dur)
    out = (np.sin(2 * np.pi * 50 * t) * 0.22 + np.sin(2 * np.pi * 100 * t) * 0.08
           + np.sin(2 * np.pi * 150 * t) * 0.03)
    out += lowpass(white(dur, seed), 300) * 0.06
    out *= 0.9 + 0.1 * np.sin(2 * np.pi * 0.2 * t)
    return loopify(out, 1.0)


# ---------------------------------------------------------------------------
# SFX
# ---------------------------------------------------------------------------

def knock(seed=20, low=86.0, thump=0.9):
    dur = 0.42
    t = time_axis(dur)
    body = np.sin(2 * np.pi * (low + 30 * np.exp(-t * 40)) * t) * decay_env(len(t), 0.001, 0.055)
    click = bandpass(white(dur, seed), 700, 4200) * decay_env(len(t), 0.0005, 0.012) * 0.55
    wood = bandpass(white(dur, seed + 1), 180, 900) * decay_env(len(t), 0.002, 0.07) * 0.5
    return (body * thump + click + wood) * 0.9


def knock_pattern(count=3, gap=0.34, seed=30, accelerating=False):
    total = count * gap + 1.0
    out = np.zeros(int(SR * total))
    for i in range(count):
        g = gap * (0.88 ** i if accelerating else 1.0)
        at = int((i * g) * SR)
        seg = knock(seed + i, low=86.0 - i * 2, thump=0.9 if i == 0 else 0.75)
        end = min(len(out), at + len(seg))
        out[at:end] += seg[: end - at]
    return out


def footsteps(seed=40, count=4):
    gap = 0.52
    out = np.zeros(int(SR * (count * gap + 0.6)))
    for i in range(count):
        at = int(i * gap * SR)
        dur = 0.30
        thud = tone(70 - i * 3, dur, 0.5, tau=0.09)
        scuff = bandpass(white(dur, seed + i), 250, 2600) * decay_env(int(dur * SR), 0.003, 0.05) * 0.35
        seg = thud + scuff
        end = min(len(out), at + len(seg))
        out[at:end] += seg[: end - at] * (1.0 - 0.12 * i)
    return out


def whisper(seed=50, dur=3.6):
    src = white(dur, seed)
    # syllable envelope: bursts with pauses
    env = np.zeros(int(SR * dur))
    places = sorted([rng(seed + 1).uniform(0.1, dur - 0.35) for _ in range(int(dur * 3.2))])
    for p in places:
        ln = rng(seed + 2).uniform(0.10, 0.30)
        idx = int(p * SR)
        n = int(ln * SR)
        if idx + n > len(env):
            continue
        e = np.sin(np.linspace(0, math.pi, n)) ** 1.5
        env[idx: idx + n] += e * rng(seed + 3).uniform(0.35, 1.0)
    voiced = bandpass(src, 700, 3600) * env
    breath = bandpass(white(dur, seed + 4), 300, 1800) * lowpass(env, 8) * 0.25
    # a faint pitched thread underneath, like speech heard through a wall
    t = time_axis(dur)
    thread = np.sin(2 * np.pi * (128 + 8 * np.sin(2 * np.pi * 0.7 * t)) * t) * 0.05 * lowpass(env, 6)
    out = reverb(voiced + breath + thread, decay=0.7, mix=0.4, seed=seed + 5)
    return out * 0.55


def thunder(seed=60, dur=6.5, close=True):
    t = time_axis(dur)
    rumble = lowpass(white(dur, seed), 110) * np.exp(-t / 1.6) * 1.4
    sub = np.sin(2 * np.pi * 34 * t) * np.exp(-t / 1.1) * 0.5
    crack = bandpass(white(0.5, seed + 1), 600, 6000) * decay_env(int(0.5 * SR), 0.001, 0.09) * (0.6 if close else 0.15)
    out = rumble + sub
    out[: len(crack)] += crack
    # rolling echoes
    for i, at in enumerate([0.35, 0.9, 1.5]):
        idx = int(at * SR)
        seg = lowpass(white(2.2, seed + 10 + i), 220) * decay_env(int(2.2 * SR), 0.05, 0.6) * (0.35 / (i + 1))
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx]
    return reverb(out, decay=1.2, mix=0.3, seed=seed + 2) * 0.85


def door_creak(seed=70, dur=2.8):
    t = time_axis(dur)
    f = 240 - 90 * (t / dur) + 12 * np.sin(2 * np.pi * 3.1 * t)
    phase = np.cumsum(2 * np.pi * f / SR)
    tone_ = np.sin(phase) * 0.18
    scrape = bandpass(white(dur, seed), 500, 3200) * (0.12 * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * t)))
    out = (tone_ + scrape) * decay_env(len(t), 0.15, 1.1)
    return reverb(out, decay=0.6, mix=0.35, seed=seed + 1)


def chain(seed=80):
    out = np.zeros(int(SR * 1.5))
    for i in range(9):
        at = int((i * 0.11 + rng(seed + i).uniform(0, 0.05)) * SR)
        dur = 0.16
        f = rng(seed + i).uniform(1800, 5200)
        seg = tone(f, dur, 0.28, partials=((1, 1), (1.7, 0.4), (2.6, 0.2)), tau=0.04)
        seg += bandpass(white(dur, seed + i + 4), 2000, 9000) * decay_env(int(dur * SR), 0.0005, 0.01) * 0.2
        end = min(len(out), at + len(seg))
        out[at:end] += seg[: end - at]
    return reverb(out, decay=0.4, mix=0.3, seed=seed + 9)


def lock_click(seed=90):
    dur = 0.55
    out = np.zeros(int(SR * dur))
    for i, at in enumerate([0.0, 0.16, 0.30]):
        f = rng(seed + i).uniform(900, 2200)
        seg = tone(f, 0.12, 0.3, tau=0.03)
        seg += bandpass(white(0.12, seed + i + 5), 1500, 8000) * decay_env(int(0.12 * SR), 0.0005, 0.008) * 0.5
        idx = int(at * SR)
        out[idx: idx + len(seg)] += seg
    return out


def tv_static(dur=3.0, seed=100):
    x = white(dur, seed)
    out = highpass(x, 900) * 0.6 + bandpass(x, 100, 700) * 0.1
    t = time_axis(dur)
    out *= 0.6 + 0.4 * (np.sin(2 * np.pi * 0.9 * t) > 0.2)
    return out


def heartbeat(seed=110):
    out = np.zeros(int(SR * 1.6))
    for i, at in enumerate([0.0, 0.30]):
        dur = 0.35
        seg = np.sin(2 * np.pi * (52 - 10 * time_axis(dur)) * time_axis(dur)) * decay_env(int(dur * SR), 0.004, 0.08)
        seg *= 0.9 if i == 0 else 0.6
        idx = int(at * SR)
        out[idx: idx + len(seg)] += seg
    return out


def drip(seed=120):
    dur = 1.4
    t = time_axis(dur)
    f = 1500 * np.exp(-t * 9) + 380
    out = np.sin(np.cumsum(2 * np.pi * f / SR)) * decay_env(len(t), 0.001, 0.05) * 0.5
    return reverb(out, decay=0.5, mix=0.5, seed=seed + 1)


def switch(seed=130):
    dur = 0.3
    out = bandpass(white(dur, seed), 800, 7000) * decay_env(int(dur * SR), 0.0005, 0.012) * 0.7
    out += tone(160, dur, 0.2, tau=0.05)
    return out


def stinger(seed=140):
    dur = 4.5
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f in [55.0, 58.3, 82.4, 41.2]:
        out += np.sin(2 * np.pi * f * t) * 0.16
    out *= np.exp(-t / 1.4)
    swell = bandpass(white(dur, seed), 200, 5000) * np.minimum(t / 0.8, 1) * np.exp(-t / 2.2) * 0.25
    return reverb(out + swell, decay=1.0, mix=0.35, seed=seed + 1)


def ending_swell(seed=150):
    dur = 9.0
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f in [36.7, 55.0, 73.4, 110.0, 146.8]:
        out += np.sin(2 * np.pi * f * t) * 0.09 * (0.4 + 0.6 * np.minimum(t / 4.0, 1))
    out += bandpass(white(dur, seed), 300, 6000) * np.minimum(t / 6.0, 1) * 0.05
    return reverb(out, decay=2.0, mix=0.4, seed=seed + 1)


def phone_vibrate(seed=160):
    dur = 1.3
    t = time_axis(dur)
    carrier = np.sin(2 * np.pi * 72 * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 26 * t)))
    carrier += bandpass(white(dur, seed), 80, 400) * 0.2
    env = np.minimum(t / 0.05, 1) * np.minimum((dur - t) / 0.1, 1)
    return carrier * env * 0.6


def phone_ping(seed=170):
    dur = 1.8
    out = np.zeros(int(SR * dur))
    for i, f in enumerate([1318.5, 1760.0]):
        seg = tone(f, 1.4, 0.35, partials=((1, 1), (2, 0.2)), tau=0.35)
        idx = int(i * 0.18 * SR)
        out[idx: idx + len(seg)] += seg
    return reverb(out, decay=0.6, mix=0.35, seed=seed + 1)


def phone_dial(seed=180):
    dur = 2.4
    out = np.zeros(int(SR * dur))
    for i, f in enumerate([697, 1209, 770, 1477, 852, 1336]):
        seg = tone(f, 0.16, 0.18, tau=0.3)
        idx = int((i * 0.22) * SR)
        out[idx: idx + len(seg)] += seg
    return out


def breathing(seed=190):
    dur = 6.0
    t = time_axis(dur)
    out = bandpass(white(dur, seed), 300, 1600) * 0.14
    env = (0.5 + 0.5 * np.sin(2 * np.pi * 0.22 * t - 1.2)) ** 2
    return out * env


def ui_hover(seed=200):
    dur = 0.12
    return tone(1180, dur, 0.18, tau=0.03) + tone(590, dur, 0.08, tau=0.04)


def ui_click(seed=210):
    dur = 0.18
    x = bandpass(white(dur, seed), 900, 6000) * decay_env(int(dur * SR), 0.0005, 0.009) * 0.5
    return x + tone(320, dur, 0.18, tau=0.03)


def ui_back(seed=220):
    dur = 0.25
    return tone(420, dur, 0.2, tau=0.05) + tone(260, dur, 0.14, tau=0.06)


def ui_error(seed=230):
    dur = 0.4
    return (tone(140, dur, 0.2, tau=0.08) + tone(147, dur, 0.12, tau=0.08))


def type_tick(seed=240):
    dur = 0.05
    return bandpass(white(dur, seed), 2000, 7000) * decay_env(int(dur * SR), 0.0003, 0.004) * 0.25


def page_turn(seed=250):
    dur = 0.5
    return bandpass(white(dur, seed), 600, 5000) * decay_env(int(dur * SR), 0.03, 0.11) * 0.4


# ---------------------------------------------------------------------------
# Stairwell chapter
# ---------------------------------------------------------------------------

def stairwell_hum(dur=20.0, seed=300):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(36.7, 0.26), (49.0, 0.16), (73.4, 0.10), (98.0, 0.05)]:
        lfo = 0.75 + 0.25 * np.sin(2 * np.pi * (0.031 + f * 0.0003) * t + f * 0.7)
        out += a * lfo * np.sin(2 * np.pi * f * t)
    out += bandpass(pink(dur, seed), 90, 1600) * 0.10
    # a pipe settles somewhere above
    for k, at in enumerate([4.4, 11.2, 16.7]):
        idx = int(at * SR)
        seg = bandpass(white(0.9, seed + k), 300, 1400) * decay_env(int(0.9 * SR), 0.01, 0.22)
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx] * 0.09
    out = reverb(out, decay=1.6, mix=0.34, seed=seed + 3)
    return loopify(out, 2.0)


def fluorescent_buzz(dur=7.0, seed=310):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(100.0, 0.16), (200.0, 0.07), (300.0, 0.035)]:
        out += a * np.sin(2 * np.pi * f * t + 0.3)
    out *= 0.85 + 0.15 * np.sin(2 * np.pi * 7.3 * t)
    crackle = bandpass(white(dur, seed), 1800, 7000) * 0.03
    out += crackle
    return loopify(out, 0.8)


def neighbor_tv(dur=9.0, seed=320):
    t = time_axis(dur)
    static = bandpass(white(dur, seed), 500, 4200) * 0.12
    # muffled, wordless voices under the static
    voice = np.zeros_like(t)
    for f, a in [(118.0, 0.05), (176.0, 0.03), (233.0, 0.02)]:
        voice += a * np.sin(2 * np.pi * f * t + np.sin(2 * np.pi * 3.1 * t))
    voice *= 0.5 + 0.5 * np.maximum(0.0, np.sin(2 * np.pi * 0.42 * t))
    out = static + lowpass(voice, 900) * 0.8
    out = reverb(out, decay=0.8, mix=0.2, seed=seed + 1)
    return loopify(out, 1.0)


def lift_chime(seed=330):
    dur = 2.4
    out = tone(880.0, dur, 0.22, tau=0.55) + tone(660.0, dur, 0.16, tau=0.7)
    out[: int(0.02 * SR)] *= np.linspace(0, 1, int(0.02 * SR))
    return out


def pipe_knock(seed=340):
    dur = 2.2
    out = np.zeros(int(dur * SR))
    for k, at in enumerate([0.0, 0.42, 1.55]):
        idx = int(at * SR)
        seg = bandpass(white(0.35, seed + k), 400, 2600) * decay_env(int(0.35 * SR), 0.002, 0.09)
        seg += tone(196.0, 0.35, 0.16, tau=0.12)[: len(seg)]
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx]
    return out


def night_lobby(dur=24.0, seed=350):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(41.2, 0.16), (61.7, 0.09), (82.4, 0.05)]:
        out += a * np.sin(2 * np.pi * f * t) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.07 * t))
    rain = bandpass(white(dur, seed), 700, 5200) * 0.055
    out += rain
    for k, at in enumerate([6.0, 15.5]):
        idx = int(at * SR)
        seg = tone(523.25, 2.0, 0.05, tau=0.8)[: int(1.2 * SR)]
        end = min(len(out), idx + len(seg))
        out[idx:end] += seg[: end - idx]
    return loopify(reverb(out, decay=1.8, mix=0.3, seed=seed + 2), 2.0)


def cctv_hum(dur=12.0, seed=360):
    t = time_axis(dur)
    out = np.zeros_like(t)
    for f, a in [(60.0, 0.12), (120.0, 0.05), (180.0, 0.02)]:
        out += a * np.sin(2 * np.pi * f * t)
    out += bandpass(white(dur, seed), 900, 4200) * 0.018
    out *= 0.9 + 0.1 * np.sin(2 * np.pi * 0.33 * t)
    return loopify(out, 1.0)


def entity_breath(dur=14.0, seed=370):
    t = time_axis(dur)
    envelope = 0.5 + 0.5 * np.sin(2 * np.pi * 0.11 * t - np.pi / 2)
    noise = bandpass(white(dur, seed), 120, 900) * 0.16
    out = noise * (envelope ** 2)
    out += lowpass(white(dur, seed + 1), 90) * 0.05
    return loopify(reverb(out, decay=1.4, mix=0.4, seed=seed + 3), 1.6)


def task_chime():
    dur = 1.8
    out = tone(659.25, dur, 0.10, tau=0.45) + tone(987.77, dur, 0.06, tau=0.35)
    out[: int(0.015 * SR)] *= np.linspace(0, 1, int(0.015 * SR))
    return out


def camera_switch(seed=380):
    dur = 0.7
    out = bandpass(white(dur, seed), 1200, 6000) * decay_env(int(dur * SR), 0.001, 0.06) * 0.25
    click = tone(220.0, 0.08, 0.08, tau=0.03)
    out[: click.size] += click
    return out



def archive_hum(dur=20.0, seed=400):
    t = time_axis(dur)
    base = lowpass(white(dur, seed), 180) * 0.18
    base += bandpass(white(dur, seed + 1), 300, 1400) * 0.035
    paper = bandpass(white(dur, seed + 2), 1800, 5200) * (0.012 + 0.008 * np.sin(2 * np.pi * 0.07 * t))
    return loopify(reverb(base + paper, decay=0.9, mix=0.28, seed=seed + 3), 1.4)


def laundry_hum(dur=18.0, seed=410):
    t = time_axis(dur)
    machine = tone(49.0, dur, 0.10, partials=((1, 1.0), (2, 0.4), (3, 0.18))) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.13 * t))
    water = bandpass(white(dur, seed), 200, 2600) * 0.05
    drip = np.zeros_like(t)
    for at in (2.4, 6.8, 11.2, 15.6):
        i = int(at * SR)
        n = min(int(0.35 * SR), len(drip) - i)
        drip[i:i + n] += decay_env(n, 0.002, 0.06) * 0.12
    return loopify(machine + water + drip, 1.2)


def flat_hum(dur=20.0, seed=420):
    t = time_axis(dur)
    room = lowpass(white(dur, seed), 220) * 0.14
    tv = bandpass(white(dur, seed + 1), 400, 2200) * 0.035 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.05 * t))
    fridge = tone(58.0, dur, 0.05, partials=((1, 1.0), (2, 0.2)))
    return loopify(reverb(room + tv + fridge, decay=0.7, mix=0.2, seed=seed + 2), 1.3)


def room_4a_memory(dur=24.0, seed=430):
    t = time_axis(dur)
    base = lowpass(white(dur, seed), 240) * 0.13
    fridge = tone(65.4, dur, 0.045, partials=((1, 1.0), (2, 0.18)))
    music = np.zeros_like(t)
    notes = (392.0, 466.16, 523.25, 466.16, 392.0, 349.23)
    for k, freq in enumerate(notes):
        at = 2.0 + k * 3.4
        i = int(at * SR)
        n = min(int(4.2 * SR), len(music) - i)
        if n <= 0:
            continue
        music[i:i + n] += tone(freq, n / SR, 0.035, partials=((1, 1.0), (2, 0.25), (3, 0.1)), tau=1.6)[:n]
    return loopify(reverb(base + fridge + music, decay=1.6, mix=0.4, seed=seed + 1), 1.8)


def wind_gust(seed=440):
    dur = 3.4
    t = time_axis(dur)
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.4
    gust = bandpass(white(dur, seed), 180, 2400) * env * 0.4
    return fade(gust, 0.2, 0.6)


def ventilation(seed=450):
    dur = 5.0
    t = time_axis(dur)
    air = bandpass(white(dur, seed), 120, 900) * 0.12
    pulse = 0.7 + 0.3 * np.sin(2 * np.pi * 0.6 * t)
    return fade(air * pulse, 0.2, 0.5)


def distant_footsteps(seed=460):
    out = reverb(footsteps(seed, 6), decay=1.3, mix=0.5, seed=seed + 1)
    return fade(lowpass(out, 2400) * 0.55, 0.05, 0.4)


def whisper_crowd(seed=470):
    a = whisper(seed, 3.2)
    b = whisper(seed + 1, 3.8)
    c = whisper(seed + 2, 4.4)
    n = max(len(a), len(b), len(c))
    out = np.zeros(n)
    for sig in (a, b, c):
        out[: len(sig)] += sig
    return normalize(fade(out / 3.0, 0.3, 0.8), 0.5)


def phone_interference(seed=480):
    dur = 2.6
    t = time_axis(dur)
    ring = tone(440.0, dur, 0.06, partials=((1, 1.0), (2, 0.3))) * (np.sin(2 * np.pi * 7.0 * t) > 0.2)
    hiss = bandpass(white(dur, seed), 900, 4800) * 0.05
    clicks = np.zeros_like(t)
    for at in (0.15, 0.9, 1.7, 2.3):
        i = int(at * SR)
        n = min(int(0.05 * SR), len(clicks) - i)
        clicks[i:i + n] += decay_env(n, 0.001, 0.015) * 0.25
    return fade(ring + hiss + clicks, 0.01, 0.2)


def main():
    write("ambience/room_drone.wav", room_drone(), peak=0.55, stereo_spread=0.011)
    write("ambience/menu_drone.wav", menu_drone(), peak=0.6, stereo_spread=0.013)
    write("ambience/rain_loop.wav", rain_loop(), peak=0.5, stereo_spread=0.004)
    write("ambience/wind_loop.wav", wind_loop(), peak=0.42, stereo_spread=0.009)
    write("ambience/fridge_hum.wav", fridge_hum(), peak=0.35)
    write("ambience/breathing.wav", breathing(), peak=0.4)
    write("ambience/stairwell_hum.wav", stairwell_hum(), peak=0.5, stereo_spread=0.012)
    write("ambience/fluorescent_buzz.wav", fluorescent_buzz(), peak=0.28)
    write("ambience/neighbor_tv.wav", neighbor_tv(), peak=0.34, stereo_spread=0.018)
    write("ambience/night_lobby.wav", night_lobby(), peak=0.42, stereo_spread=0.014)
    write("ambience/cctv_hum.wav", cctv_hum(), peak=0.22)
    write("ambience/entity_breath.wav", entity_breath(), peak=0.3, stereo_spread=0.02)
    write("ambience/archive_hum.wav", archive_hum(), peak=0.34, stereo_spread=0.013)
    write("ambience/laundry_hum.wav", laundry_hum(), peak=0.36, stereo_spread=0.01)
    write("ambience/flat_hum.wav", flat_hum(), peak=0.32, stereo_spread=0.012)
    write("ambience/room_4a_memory.wav", room_4a_memory(), peak=0.34, stereo_spread=0.016)
    write("ambience/ventilation.wav", ventilation(), peak=0.24, stereo_spread=0.008)

    write("music/prologue_theme.wav", room_drone(30.0, 33), peak=0.42, stereo_spread=0.02)

    write("sfx/knock_single.wav", knock(), peak=0.75)
    write("sfx/knock_triple.wav", knock_pattern(3, 0.36), peak=0.8)
    write("sfx/knock_five.wav", knock_pattern(5, 0.24, seed=35, accelerating=True), peak=0.85)
    write("sfx/footsteps.wav", footsteps(), peak=0.55)
    write("sfx/whisper_1.wav", whisper(51), peak=0.45, stereo_spread=0.02)
    write("sfx/whisper_2.wav", whisper(52), peak=0.45, stereo_spread=0.025)
    write("sfx/whisper_3.wav", whisper(53, 5.0), peak=0.4, stereo_spread=0.03)
    write("sfx/thunder_close.wav", thunder(61, close=True), peak=0.8)
    write("sfx/thunder_far.wav", thunder(62, 8.0, close=False), peak=0.5)
    write("sfx/door_creak.wav", door_creak(), peak=0.6)
    write("sfx/chain_rattle.wav", chain(), peak=0.6)
    write("sfx/lock_click.wav", lock_click(), peak=0.65)
    write("sfx/tv_static.wav", tv_static(), peak=0.4)
    write("sfx/heartbeat.wav", heartbeat(), peak=0.55)
    write("sfx/drip.wav", drip(), peak=0.5)
    write("sfx/switch.wav", switch(), peak=0.55)
    write("sfx/stinger.wav", stinger(), peak=0.7)
    write("sfx/ending_swell.wav", ending_swell(), peak=0.55)
    write("sfx/phone_vibrate.wav", phone_vibrate(), peak=0.5)
    write("sfx/phone_ping.wav", phone_ping(), peak=0.5)
    write("sfx/phone_dial.wav", phone_dial(), peak=0.35)
    write("sfx/lift_chime.wav", lift_chime(), peak=0.5)
    write("sfx/pipe_knock.wav", pipe_knock(), peak=0.6)
    write("sfx/task_chime.wav", task_chime(), peak=0.4)
    write("sfx/camera_switch.wav", camera_switch(), peak=0.35)
    write("sfx/wind_gust.wav", wind_gust(), peak=0.5)
    write("sfx/distant_footsteps.wav", distant_footsteps(), peak=0.4, stereo_spread=0.02)
    write("sfx/whisper_crowd.wav", whisper_crowd(), peak=0.42, stereo_spread=0.03)
    write("sfx/phone_interference.wav", phone_interference(), peak=0.35)
    write("sfx/ventilation.wav", ventilation(), peak=0.3)

    write("ui/hover.wav", ui_hover(), peak=0.35)
    write("ui/click.wav", ui_click(), peak=0.5)
    write("ui/back.wav", ui_back(), peak=0.45)
    write("ui/error.wav", ui_error(), peak=0.4)
    write("ui/type.wav", type_tick(), peak=0.3)
    write("ui/page.wav", page_turn(), peak=0.35)
    print("audio generation complete")


if __name__ == "__main__":
    main()
