"""Makes the sounds of a race in assets/sounds and its short win and lose tunes in
assets/music. Run: python3 tools/make_race_sounds.py   (needs numpy and ffmpeg)

The first Monster Garden makes the same sounds live in the browser.
"""
import pathlib, wave
import numpy as np
import make_music
from make_music import Track, save

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sounds"
RATE = 32000
random = np.random.default_rng(3)


def tone(freq, seconds, kind, volume, to=None):
    t = np.arange(int((seconds + 0.03) * RATE)) / RATE
    pitch = freq * ((to or freq) / freq) ** np.clip(t / seconds, 0, 1)
    phase = np.cumsum(pitch) / RATE
    wave_ = {"sine": np.sin(2 * np.pi * phase), "triangle": 2 * abs(2 * (phase % 1) - 1) - 1, "square": np.sign(np.sin(2 * np.pi * phase)) * 0.6}[kind]
    return wave_ * volume * np.clip(t / 0.008, 0, 1) * 0.0005 ** np.clip((t - 0.008) / seconds, 0, 1)


def air(low, high, seconds, volume, q=1.0):
    """Noise that sweeps from one frequency to another."""
    n = int(seconds * RATE)
    t = np.arange(n) / n
    noise = random.uniform(-1, 1, n)
    out, a, b = np.zeros(n), 0.0, 0.0
    for i in range(n):
        f = 2 * np.sin(np.pi * low * (high / low) ** t[i] / RATE)
        a += f * b
        b += f * (noise[i] - a - b / q)
        out[i] = b
    return out * volume * np.clip(t / 0.3, 0, 1) * 0.002 ** np.clip((t - 0.3) / 0.7, 0, 1)


def mix(*parts):
    out = np.zeros(max(int(at * RATE) + len(s) for at, s in parts))
    for at, s in parts:
        out[int(at * RATE):int(at * RATE) + len(s)] += s
    return out


def store(name, sound):
    print(f"{name}: {len(sound) / RATE:.2f} s, loudest {abs(sound).max():.2f}")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((np.clip(sound, -1, 1) * 32000).astype("<i2").tobytes())


store("race_climb", mix((0, air(3200, 3000, 0.06, 0.35, 2)), (0, tone(520, 0.05, "triangle", 0.3, 380)), (0.04, tone(1300, 0.02, "square", 0.05))))
store("race_swim", mix((0, air(500, 1100, 0.16, 0.5)), (0, tone(420, 0.09, "sine", 0.35, 900)), (0.07, tone(560, 0.07, "sine", 0.22, 1200))))
store("race_fly", mix((0, air(500, 1400, 0.2, 0.5)), (0, tone(430, 0.14, "triangle", 0.2, 260)), (0.02, tone(900, 0.06, "sine", 0.06))))
store("race_nitro", mix((0, air(1200, 2600, 0.2, 0.5, 0.8)), (0, tone(300, 0.2, "sine", 0.14, 720))))
store("race_dash", mix((0, air(700, 3400, 0.32, 0.7)), (0, tone(700, 0.16, "triangle", 0.25, 1500)), (0.1, tone(1500, 0.1, "sine", 0.12, 2300))))
store("race_peep", mix((0, tone(880, 0.14, "sine", 0.6, 1038)), (0, tone(1760, 0.1, "triangle", 0.12))))
store("race_go", mix(*[(i * 0.07, tone(f, 0.16, "triangle", 0.4)) for i, f in enumerate([1047, 1319, 1568, 2093])], (0, tone(500, 0.25, "sine", 0.3, 1100)), (0, air(1500, 5000, 0.35, 0.4))))
store("race_zap", mix((0, tone(1900, 0.16, "square", 0.22, 300)), (0, air(3000, 6000, 0.18, 0.4)), (0.06, tone(1500, 0.12, "square", 0.16, 240))))

UNIT = 0.125
win = Track(5.5)
for at, midi, long in [[0, 72, .9], [1, 76, .9], [2, 79, .9], [3, 84, 2.6], [6, 79, .9], [7, 84, .9], [8, 88, 2.6], [11, 81, .9], [12, 84, .9], [13, 88, .9], [14, 91, 3.4]]:
    win.tone(at * UNIT, midi, long * UNIT, "sawtooth", .12, 3200, .01, .08)
    win.tone(at * UNIT, midi - 12, long * UNIT, "square", .05, 1800, .01, .08)
for midi in (72, 76, 79):
    win.tone(18 * UNIT, midi, 11 * UNIT, "triangle", .1, 2500, .01, .08)
win.tone(18 * UNIT, 84, 11 * UNIT, "sawtooth", .1, 3200, .01, .08)
win.tone(18 * UNIT, 48, 11 * UNIT, "triangle", .22, 900, .01, .08)
win.tone(18 * UNIT, 36, 3 * UNIT, "triangle", .25, 500, .01, .08)
for i, midi in enumerate([84, 88, 91, 96, 91, 88, 96, 100]):
    win.tone((20 + i * .9) * UNIT, midi, .9 * UNIT, "sine", .07, 6000, .01, .08)
win.kick(18 * UNIT)
win.noise(18 * UNIT, .5, .12, 6000, .6)
save(make_music.OUT / "win.ogg", win.sound * 1.1, make_music.RATE)

lose = Track(5.0)
for at, midi, long in [[0, 76, 3], [3, 74, 3], [6, 72, 3], [9, 69, 8]]:
    lose.tone(at * 1.1 * UNIT, midi, long * 1.05 * UNIT, "triangle", .15, 2200, .01, .08)
    lose.tone(at * 1.1 * UNIT, midi + 12, long * UNIT, "sine", .035, 3000, .01, .08)
lose.tone(9.9 * UNIT, 45, 8 * UNIT, "triangle", .22, 700, .01, .08)
for midi in (57, 60, 64):
    lose.tone(9.9 * UNIT, midi, 8 * UNIT, "sine", .06, 2000, .01, .08)
lose.tone(19 * UNIT, 64, 3 * UNIT, "triangle", .1, 1500, .01, .08)
lose.tone(22 * UNIT, 62, 5 * UNIT, "triangle", .08, 1200, .01, .08)
save(make_music.OUT / "lose.ogg", lose.sound * 1.3, make_music.RATE)

# The portal between two worlds: it hums up, sparkles, and takes the monster at 3.4 s.
portal = [(0, tone(180, 3.4, "sine", 0.16, 1400) * 1.0), (0, tone(90, 3.4, "triangle", 0.12, 700))]
portal += [(i * 0.22, air(800 + i * 260, 900 + i * 280, 0.35, 0.12 + 0.012 * i, 2)) for i in range(14)]
portal += [(0.8 + i * 0.32, tone(440 * 2 ** ((m - 69) / 12), 0.4, "triangle", 0.16)) for i, m in enumerate([72, 76, 79, 84, 88, 91, 96])]
portal += [(3.4, air(500, 2600, 0.8, 0.6, 0.7))]
portal += [(3.4 + i * 0.05, tone(440 * 2 ** ((m - 69) / 12), 1.2, "sine", 0.17)) for i, m in enumerate([84, 88, 91, 96])]
store("portal", mix(*portal))
