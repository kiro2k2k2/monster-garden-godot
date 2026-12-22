"""Makes assets/music/intro.ogg, the music of the intro.
Run: python3 tools/make_intro_music.py   (needs numpy and ffmpeg)

Six bars while the dragon flies, then the eggs open and a 16 bar tune repeats.
intro.gd uses the same times: LOOP is where the eggs open.
"""
import numpy as np
from make_music import OUT, RATE, Track, save

EIGHTH = 60 / 128 / 2
BAR = EIGHTH * 8
LOOP = BAR * 6
BARS = 22

CHORDS = {"C": (48, [60, 64, 67]), "G": (43, [59, 62, 67]), "Am": (45, [57, 60, 64]), "F": (41, [57, 60, 65]), "Dm": (50, [57, 62, 65]), "Em": (40, [59, 64, 67])}
# Notes as [eighth, note, length].
FLIGHT = [
    [[0, 69, 1], [1, 72, 1], [2, 74, 1], [3, 76, 3], [6, 74, 1], [7, 72, 1]],
    [[0, 74, 1], [1, 76, 1], [2, 79, 1], [3, 81, 3], [6, 79, 1], [7, 76, 1]],
    [[0, 81, 1], [1, 84, 1], [2, 81, 1], [3, 79, 2], [5, 76, 1], [6, 79, 2]],
    [[0, 76, 1], [1, 74, 1], [2, 72, 1], [3, 74, 2], [5, 76, 1], [6, 79, 2]],
    [[0, 81, 1], [1, 79, 1], [2, 76, 1], [3, 74, 1], [4, 76, 1], [5, 74, 1], [6, 72, 1], [7, 74, 1]],
]
TUNE_A = [
    [[0, 76, 1], [1, 79, 2], [3, 79, 1], [4, 81, 1], [5, 79, 1], [6, 76, 2]],
    [[0, 74, 1], [1, 79, 2], [3, 79, 1], [4, 83, 1], [5, 79, 1], [6, 74, 2]],
    [[0, 76, 1], [1, 81, 2], [3, 81, 1], [4, 84, 1], [5, 83, 1], [6, 81, 1], [7, 79, 1]],
    [[0, 81, 3], [3, 79, 1], [4, 77, 2], [6, 79, 1], [7, 81, 1]],
    [[0, 84, 2], [2, 79, 1], [3, 76, 1], [4, 79, 1], [5, 84, 1], [6, 86, 1], [7, 88, 1]],
    [[0, 86, 2], [2, 83, 1], [3, 79, 1], [4, 83, 1], [5, 86, 1], [6, 84, 1], [7, 83, 1]],
    [[0, 81, 1], [1, 84, 1], [2, 81, 1], [3, 79, 1], [4, 83, 1], [5, 86, 1], [6, 83, 1], [7, 79, 1]],
    [[0, 84, 2], [2, 79, 1], [3, 84, 1], [4, 84, 3]],
]
TUNE_B = [
    [[0, 84, 2], [2, 81, 1], [3, 84, 1], [4, 86, 1], [5, 84, 1], [6, 81, 2]],
    [[0, 81, 1], [1, 79, 1], [2, 77, 1], [3, 81, 3], [6, 77, 1], [7, 79, 1]],
    [[0, 79, 1], [1, 76, 1], [2, 79, 1], [3, 84, 2], [5, 83, 1], [6, 84, 2]],
    [[0, 86, 2], [2, 83, 1], [3, 86, 1], [4, 88, 1], [5, 86, 1], [6, 83, 2]],
    [[0, 88, 2], [2, 84, 1], [3, 81, 1], [4, 84, 1], [5, 88, 1], [6, 86, 1], [7, 84, 1]],
    [[0, 81, 1], [1, 84, 1], [2, 86, 1], [3, 84, 3], [6, 81, 1], [7, 84, 1]],
    [[0, 83, 1], [1, 79, 1], [2, 83, 1], [3, 86, 1], [4, 88, 1], [5, 86, 1], [6, 83, 1], [7, 86, 1]],
    [[0, 84, 1], [2, 79, 1], [4, 84, 2], [6, 74, 1], [7, 79, 1]],
]
ROOTS_A = ["C", "G", "Am", "F", "C", "Em", "F", "C"]
ROOTS_B = ["Am", "F", "C", "G", "Am", "F", "G", "C"]


class Song(Track):
    """What rings on after the end belongs to the start of the loop."""

    def add(self, at, wave):
        place = round(at * RATE) + np.arange(len(wave))
        loop = round(LOOP * RATE)
        late = place >= len(self.sound)
        place[late] = loop + (place[late] - len(self.sound)) % (len(self.sound) - loop)
        np.add.at(self.sound, place, wave)

    def pluck(self, at, midi, vol, ring=0.7):
        """Like a zither string."""
        t = np.arange(int(ring * 1.6 * RATE)) / RATE
        freq = 440 * 2 ** ((midi - 69) / 12) * (1 + 0.012 * np.exp(-t * 40))
        phase = 2 * np.pi * np.cumsum(freq) / RATE
        wave = sum(np.sin(k * phase) / k ** 1.25 * np.exp(-t * (3.0 + 2.2 * k) / ring) for k in range(1, 9))
        self.add(at, wave * vol * np.minimum(t / 0.003, 1))

    def bell(self, at, midi, vol):
        self.tone(at, midi, 0.1, "sine", vol, a=0.002, r=0.6)
        self.tone(at, midi + 12, 0.05, "sine", vol * 0.35, a=0.002, r=0.3)

    def drum(self, at, vol, low=62.0):
        """A big soft drum."""
        t = np.arange(int(0.5 * RATE)) / RATE
        freq = low + 55 * np.exp(-t * 30)
        self.add(at, np.sin(2 * np.pi * np.cumsum(freq) / RATE) * vol * np.exp(-t * 9))
        self.noise(at, 0.05, vol * 0.35, 900, 0.8)

    def shine(self, at, vol, seconds):
        """Cymbal and gong when the eggs open."""
        self.noise(at, seconds, vol, 7500, 0.5)
        for note, part in ((48, 1.0), (55.1, 0.6), (63.7, 0.4), (70.3, 0.25)):
            self.tone(at, note, 0.3, "sine", vol * part, a=0.01, r=seconds)


song = Song(BARS * BAR)
for bar, notes in enumerate(FLIGHT):
    at = bar * BAR
    for start, midi, long in notes:
        song.pluck(at + start * EIGHTH, midi, 0.15, 0.6 + long * 0.2)
        if bar >= 2:
            song.pluck(at + start * EIGHTH, midi - 12, 0.07)
    root = [45, 45, 41, 43, 43][bar]
    song.tone(at, root, BAR * 0.95, "triangle", 0.15, 900, 0.05, 0.3)
    for step in range(8):
        if step in ((0, 3, 6) if bar < 2 else (0, 2, 3, 6)):
            song.drum(at + step * EIGHTH, 0.3 if step == 0 else 0.2, 62 if step % 2 == 0 else 78)
        if bar >= 1 and step % 2:
            song.noise(at + step * EIGHTH, 0.04, 0.03 + bar * 0.006, 8500, 1)
        if bar >= 2:
            song.pluck(at + step * EIGHTH, [root + 12, root + 19, root + 24, root + 19][step % 4], 0.045, 0.3)

# The eggs shake: a drum roll and a run upwards.
at = 5 * BAR
for i in range(16):
    grow = (i + 1) / 16
    song.drum(at + i * EIGHTH / 2, 0.08 + 0.2 * grow, 70 + 25 * grow)
    song.noise(at + i * EIGHTH / 2, 0.05, 0.02 + 0.08 * grow, 4000 + 3000 * grow, 1)
    song.pluck(at + i * EIGHTH / 2, [67, 69, 72, 74, 76, 79, 81, 84][i // 2] + (12 if i % 2 else 0), 0.05 + 0.07 * grow, 0.4)
song.tone(at, 43, BAR * 0.95, "sawtooth", 0.06, 500, 1.4, 0.1)

song.shine(LOOP, 0.12, 1.8)
for bar in range(16):
    at = LOOP + bar * BAR
    second = bar >= 8
    name = (ROOTS_B if second else ROOTS_A)[bar % 8]
    root, chord = CHORDS[name]
    for start, midi, long in (TUNE_B if second else TUNE_A)[bar % 8]:
        when = at + start * EIGHTH
        song.tone(when, midi, long * EIGHTH * 0.8, "square", 0.036, 2600, 0.006, 0.08)
        song.tone(when, midi, long * EIGHTH * 0.9, "triangle", 0.10, a=0.006, r=0.12)
        song.bell(when, midi + 12, 0.035)
        if second:
            song.pluck(when, midi, 0.06, 0.5)
    for step in range(8):
        when = at + step * EIGHTH
        song.tone(when, root + [0, 12, 7, 12][step % 4], EIGHTH * 0.6, "triangle", 0.17, 1500, 0.005, 0.06)
        if step in (0, 4):
            song.kick(when)
        if step in (2, 6):
            for note in chord:
                song.tone(when, note + 12, EIGHTH * 0.4, "square", 0.018, 2200, 0.004, 0.05)
            song.noise(when, 0.09, 0.09, 2400, 0.8)
        if step % 2:
            song.noise(when, 0.035, 0.035, 9000, 1)
        song.pluck(when, chord[[0, 1, 2, 1][step % 4]] + 12, 0.028, 0.3)
    for note in chord:
        song.tone(at, note, BAR * 0.95, "sine", 0.028, a=0.2, r=0.3)
    if bar % 8 == 7:
        for i in range(4):
            song.drum(at + (6 + i / 2) * EIGHTH, 0.14 + 0.04 * i, 70 + i * 10)

print(f"loop from {LOOP:.4f} s, {BARS * BAR:.2f} s, loudest {abs(song.sound).max():.2f}")
save(OUT / "intro.ogg", np.tanh(song.sound * 1.0) * 0.8, RATE)
