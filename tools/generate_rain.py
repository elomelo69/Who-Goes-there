"""Synthesise a seamless stereo monsoon bed for Lok Kotha (original asset)."""
import numpy as np
import wave
from pathlib import Path

RATE = 44100
SECONDS = 20
N = RATE * SECONDS
rng = np.random.default_rng(20261205)

def shaped_noise(n, low, high):
    spec = np.fft.rfft(rng.normal(0, 1, n))
    freqs = np.fft.rfftfreq(n, 1 / RATE)
    band = np.exp(-0.5 * ((np.log(np.maximum(freqs, 1)) - np.log((low + high) * 0.5)) /
                          (np.log(high / low) / 2.2)) ** 2)
    out = np.fft.irfft(spec * band, n)
    return out / max(np.max(np.abs(out)), 1e-9)

# Broad rain hiss, gently breathing.
hiss = shaped_noise(N, 600, 9000) * 0.34
slow = 0.82 + 0.12 * np.sin(np.linspace(0, 10 * np.pi, N)) + 0.05 * np.sin(np.linspace(0, 23 * np.pi, N))
bed = hiss * slow

# Sparse drops on leaves and standing water.
drops = np.zeros(N)
for _ in range(260):
    at = int(rng.uniform(0, N - RATE // 4))
    length = int(rng.uniform(900, 3200))
    freq = rng.uniform(700, 2400)
    t = np.arange(length) / RATE
    env = np.exp(-t * rng.uniform(22, 48))
    drops[at:at + length] += np.sin(2 * np.pi * freq * t) * env * rng.uniform(0.02, 0.09)

# Distant water running at the edge of hearing.
rumble = shaped_noise(N, 40, 220) * 0.10

mono = bed + drops + rumble
# Make the loop join without a click by folding the tail into the head.
fade = RATE // 2
mono[:fade] += mono[-fade:]
mono = mono[:-fade]
mono = np.tanh(mono * 1.15) * 0.72
# Very slight stereo decorrelation, not a hard pan.
decor_l = np.roll(bed, 311)[:mono.size]
decor_r = np.roll(bed, 173)[:mono.size]
left = mono + decor_l * 0.05
right = mono - decor_r * 0.05
stereo = np.stack([left, right], axis=1)
stereo /= max(np.max(np.abs(stereo)), 1e-9)
stereo = (stereo * 0.33 * 32767).astype('<i2')

out = Path('assets/audio/ambience/rain_loop.wav')
out.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(out), 'wb') as f:
    f.setnchannels(2)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(stereo.tobytes())
print(out, out.stat().st_size)
