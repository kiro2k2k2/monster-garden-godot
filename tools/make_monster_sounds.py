"""Makes the monster voices and animation sounds in assets/sounds/moves.
Run: python3 tools/make_monster_sounds.py   (needs numpy and ffmpeg)

Every file has the name and the timing of an animation in monster_body.gd.
"""
import pathlib
import numpy as np
from make_music import save

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sounds" / "moves"
RATE = 32000
random = np.random.default_rng(8)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def curve(t, *points):
    """Soft line through points (time, value)."""
    xs, ys = zip(*points)
    k = np.clip(np.searchsorted(xs, t, side="right") - 1, 0, len(xs) - 2)
    xs, ys = np.array(xs, float), np.array(ys, float)
    x = np.clip((t - xs[k]) / (xs[k + 1] - xs[k]), 0, 1)
    return ys[k] + (ys[k + 1] - ys[k]) * x * x * (3 - 2 * x)


def swell(t, seconds, fade_in, fade_out):
    return np.clip(t / fade_in, 0, 1) * np.clip((seconds - t) / fade_out, 0, 1)


def sing(freq):
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def noise(length, low, high):
    """Soft noise between two frequencies."""
    spectrum = np.fft.rfft(random.uniform(-1, 1, length))
    f = np.fft.rfftfreq(length, 1 / RATE)
    out = np.fft.irfft(spectrum / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4), length)
    return out / max(abs(out).max(), 1e-9)


def voice(seconds, pitch, mouth, fade_in=0.03, fade_out=0.08, breath=0.06):
    """A small monster voice. "mouth" goes from 0 (mm) to 1 (aah)."""
    t = times(seconds)
    freq = curve(t, *pitch) * (1 + 0.012 * np.sin(2 * np.pi * 6 * t))
    opening = curve(t, *mouth)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    first, second = 320 + 560 * opening, 900 + 700 * opening
    out = np.zeros(len(t))
    for k in range(1, 13):
        f = k * freq
        out += np.sin(k * phase) * (1 / (1 + ((f - first) / 170) ** 2) + (0.12 + 0.35 * opening) / (1 + ((f - second) / 220) ** 2) + 0.10 / k ** 2)
    return (out * 0.5 + noise(len(t), 1200, 4500) * breath * (0.3 + opening)) * swell(t, seconds, fade_in, fade_out)


def bell(freq, seconds=0.7):
    t = times(seconds)
    return (np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2.76 * t) * np.exp(-t * 14)) * np.exp(-t * 5.5 / seconds) * np.clip(t / 0.004, 0, 1)


def pat(freq=190, seconds=0.09):
    """A soft foot on the ground."""
    t = times(seconds)
    return (sing(freq * (0.55 + 0.45 * np.exp(-t * 40))) + noise(len(t), 250, 1300) * 0.55) * np.exp(-t * 45) * np.clip(t / 0.004, 0, 1)


def whoosh(seconds, low, high):
    """Air that moves past. It is loudest in the middle."""
    t = times(seconds)
    return noise(len(t), low, high) * np.sin(np.pi * t / seconds) ** 2


def pad(seconds, freqs, fade_in, fade_out):
    t = times(seconds)
    return sum(np.sin(2 * np.pi * f * (1 + d) * t + i) for i, f in enumerate(freqs) for d in (0, 0.004)) / len(freqs) / 2 * swell(t, seconds, fade_in, fade_out)


def mix(name, seconds, parts, loudest):
    out = np.zeros(int(seconds * RATE))
    for at, volume, sound in parts:
        start = int(at * RATE)
        end = min(len(out), start + len(sound))
        out[start:end] += volume * sound[:end - start]
    tail = int(0.03 * RATE)
    out[-tail:] *= np.linspace(1, 0, tail)
    save(OUT / f"{name}.ogg", out / abs(out).max() * loudest, RATE)


def syllables(starts, pitches, long, mouth=1.0, breath=0.25):
    return [(at, 1.0, voice(long, [(0, f * 1.12), (long, f * 0.86)], [(0, 0.3 * mouth), (long * 0.4, mouth), (long, 0.4 * mouth)], 0.02, 0.06, breath)) for at, f in zip(starts, pitches)]


# --- idle animations ---

mix("yawn", 3.0, [(0.12, 1, voice(2.4, [(0, 300), (0.75, 450), (1.5, 340), (2.4, 190)], [(0, 0.1), (0.6, 1), (1.7, 0.9), (2.4, 0)], 0.25, 0.7, 0.16))], 0.5)

mix("scratch", 2.4, [(0.36 + 0.143 * i, 0.8 + 0.2 * (i % 2), whoosh(0.12, 1500 + 500 * (i % 2), 3600)) for i in range(12)]
    + [(0.7, 0.55, voice(1.0, [(0, 260), (0.5, 300), (1.0, 240)], [(0, 0), (0.5, 0.15), (1, 0)], 0.15, 0.4))], 0.35)

mix("praise", 4.0, [(0.8, 0.9, pad(3.1, [523, 659, 784, 1047], 0.8, 1.1)), (0.2, 0.35, voice(3.2, [(0, 330), (0.8, 523), (3.2, 523)], [(0, 0.2), (1, 0.8), (3.2, 0.3)], 0.5, 0.9))]
    + [(1.0 + 0.19 * i, 0.30, bell(f)) for i, f in enumerate([1568, 1319, 2093, 1760, 1568, 2349, 2093, 1760, 1568, 1319])], 0.5)

mix("float", 4.0, [(0.1, 0.8, pad(3.8, [440, 554, 659], 1.0, 1.2)), (0.1, 0.35, sing(curve(times(3.8), (0, 440), (1.9, 880), (3.8, 440)) * (1 + 0.01 * np.sin(2 * np.pi * 5 * times(3.8)))) * swell(times(3.8), 3.8, 0.8, 1.0))]
    + [(0.5 + 0.33 * i, 0.28, bell(f)) for i, f in enumerate([1760, 2217, 2637, 2217, 3322, 2637, 2217, 2637, 1760])], 0.42)

mix("stepdance", 3.2, [(0.125 + 0.25 * i, 0.8, pat(260 + 70 * (i % 2), 0.07)) for i in range(12)]
    + [(0.125 + 0.25 * i, 0.30, bell(f, 0.35)) for i, f in enumerate([784, 988, 1175, 988, 880, 1047, 1319, 1047, 784, 988, 1175, 1568])], 0.42)

crackle = [(0.95 + random.uniform(0, 2.4), random.uniform(0.15, 0.5), whoosh(random.uniform(0.008, 0.025), 1200, 6000)) for i in range(60)]
mix("fire", 4.6, [(0.68, 1.0, whoosh(0.5, 250, 1500)), (0.8, 0.42, noise(int(2.6 * RATE), 90, 480) * swell(times(2.6), 2.6, 0.3, 0.3)), (2.6, 0.75, whoosh(0.8, 900, 2600)), (3.36, 0.7, whoosh(0.35, 200, 900))] + crackle, 0.45)

mix("evillaugh", 3.0, syllables([0.36 + 0.2094 * i for i in range(11)], [196, 220, 208, 196, 185, 208, 196, 185, 175, 165, 147], 0.19, 1.0, 0.35), 0.55)

t = times(2.65)
buzz = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.02 * np.sin(2 * np.pi * 7 * t))) / RATE) * v for f, v in [(150, 1), (302, .7), (449, .45), (603, .3), (1210, .16), (1820, .10)])
hum = times(0.85)
mix("laser", 4.4, [(0.1, 0.8, sing(curve(hum, (0, 180), (0.85, 950))) * np.clip(hum / 0.6, 0, 1) * (0.7 + 0.3 * np.sin(2 * np.pi * 18 * hum)) * np.clip((0.85 - hum) / 0.03, 0, 1)),
    (0.92, 0.75, buzz * swell(t, 2.65, 0.04, 0.12)), (0.92, 0.5, noise(len(t), 1800, 5000) * swell(t, 2.65, 0.04, 0.15)),
    (3.5, 0.8, sing(curve(times(0.35), (0, 700), (0.35, 160))) * np.exp(-times(0.35) * 9))], 0.42)

wind = times(3.5)
mix("cloud", 4.6, [(0.12, 1.0, whoosh(0.35, 250, 1300)), (0.4, 0.40, noise(len(wind), 350, 1300) * swell(wind, 3.5, 0.6, 0.6) * (0.65 + 0.35 * np.sin(2 * np.pi * 0.7 * wind))),
    (0.5, 0.5, voice(1.0, [(0, 330), (0.45, 560), (1.0, 470)], [(0, 0.2), (0.4, 0.7), (1, 0.2)], 0.1, 0.4)), (4.2, 1.1, pat(150, 0.14))]
    + [(0.2 + 0.09 * i, 0.32, bell(f)) for i, f in enumerate([784, 988, 1175, 1568, 1976])] + [(1.5 + 0.5 * i, 0.16, bell(f)) for i, f in enumerate([1568, 1976, 1760, 2349])], 0.45)

turns = [0.12 + 0.2244 * i for i in range(7)] + [1.66 + 0.1963 * i for i in range(7)]
mix("staff", 4.6, [(at, 0.8, whoosh(0.2, 450 if at < 1.6 else 650, 1700 if at < 1.6 else 2400)) for at in turns]
    + [(3.24, 1.3, pat(130, 0.2)), (3.24, 0.5, bell(1430, 0.9)), (3.24, 0.3, bell(2210, 0.7)), (3.3, 0.8, voice(0.3, [(0, 330), (0.3, 250)], [(0, 1), (0.3, 0.6)], 0.01, 0.15, 0.3))], 0.5)

# --- tricks ---

mix("hop", 0.7, [(0.08, 1, voice(0.24, [(0, 300), (0.24, 560)], [(0, 0.1), (0.24, 0.6)])), (0.55, 0.7, pat())], 0.38)
mix("wave", 1.8, [(0.2, 1, voice(0.26, [(0, 380), (0.26, 520)], [(0, 0.2), (0.26, 0.8)])), (0.52, 1, voice(0.5, [(0, 560), (0.5, 400)], [(0, 0.8), (0.5, 0.1)], 0.03, 0.25))], 0.4)
mix("spin", 0.9, [(0.05, 1, whoosh(0.75, 400, 1800)), (0.1, 0.8, voice(0.6, [(0, 330), (0.3, 620), (0.6, 440)], [(0, 0.3), (0.3, 0.8), (0.6, 0.3)], 0.05, 0.2))], 0.38)
mix("dance", 2.4, syllables([0.196 + 0.3927 * i for i in range(5)], [392, 494, 440, 587, 523], 0.24, 0.6, 0.06) + [(0.39 * i, 0.5, pat()) for i in range(1, 6)], 0.38)
mix("cheer", 1.6, [(0.1, 1, voice(1.1, [(0, 380), (0.35, 640), (1.1, 500)], [(0, 0.1), (0.3, 1), (1.1, 0.6)], 0.04, 0.4, 0.12)), (0.4, 0.4, pat()), (0.8, 0.4, pat()), (1.18, 0.4, pat())], 0.45)
mix("laugh", 1.7, syllables([0.18 + 0.171 * i for i in range(8)], [440, 494, 466, 440, 466, 415, 392, 370], 0.15, 0.8, 0.25), 0.42)
mix("sleepy", 2.8, [(0.2, 1, voice(1.6, [(0, 280), (0.5, 380), (1.6, 200)], [(0, 0.1), (0.4, 0.8), (1.6, 0)], 0.2, 0.6, 0.15)), (1.95, 0.5, noise(int(0.7 * RATE), 200, 700) * swell(times(0.7), 0.7, 0.4, 0.25) * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * times(0.7))))], 0.4)
mix("shy", 2.2, [(0.35, 1, voice(0.45, [(0, 420), (0.45, 480)], [(0, 0), (0.45, 0.1)], 0.08, 0.2, 0.03)), (1.0, 1, voice(0.7, [(0, 520), (0.35, 440), (0.7, 500)], [(0, 0), (0.7, 0.1)], 0.08, 0.35, 0.03))], 0.32)
mix("flex", 2.0, syllables([0.28, 0.98], [230, 260], 0.34, 0.8, 0.4), 0.42)
mix("backflip", 1.0, [(0.12, 1, whoosh(0.65, 400, 2200)), (0.12, 0.8, voice(0.45, [(0, 320), (0.45, 700)], [(0, 0.2), (0.45, 0.8)], 0.03, 0.2)), (0.8, 0.9, pat(150, 0.14))], 0.42)

# --- feet ---

mix("tap", 1.8, [(at, 1, pat(230)) for at in (0.262, 0.785, 1.309)], 0.35)
for i, freq in enumerate([185, 215, 170]):
    mix(f"step{i}", 0.12, [(0, 1, pat(freq))], 0.4)

# The magic glove: a small "ow", the bottom hits the ground, stars circle, up again.
mix("slapped", 3.4, [(0.02, 1.0, voice(0.34, [(0, 620), (0.34, 330)], [(0, 1), (0.34, 0.5)], 0.01, 0.12, 0.2)), (0.28, 1.4, pat(110, 0.22))]
    + [(0.55 + 0.17 * i, 0.26, bell(f, 0.4)) for i, f in enumerate([1568, 1865, 1568, 2093, 1568, 1865, 1568, 2093, 1568, 1865, 1568])]
    + [(0.7, 0.45, voice(1.4, [(0, 300), (0.35, 380), (0.7, 290), (1.05, 370), (1.4, 270)], [(0, 0.1), (0.7, 0.3), (1.4, 0)], 0.15, 0.5)), (2.66, 0.7, voice(0.2, [(0, 330), (0.2, 520)], [(0, 0.2), (0.2, 0.7)])), (3.1, 0.7, pat())], 0.42)
