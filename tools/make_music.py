"""Makes the music in assets/music from the notes in songs.json.
Run: python3 tools/make_music.py   (needs numpy and ffmpeg)

The songs come from the first Monster Garden, which plays them live in the browser.
This does the same with the same notes, instruments and volumes, and saves loops.
"""
import json, pathlib, subprocess
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / "assets" / "music"
RATE = 44100
LOUDNESS = 0.8
random = np.random.default_rng(5)


def lowpass(freq, cutoff):
    """How much of a frequency a WebAudio low-pass filter lets through."""
    w0 = 2 * np.pi * cutoff / RATE
    alpha = np.sin(w0) / (2 * 10 ** (1 / 20))
    b0 = (1 - np.cos(w0)) / 2
    z = np.exp(-2j * np.pi * freq / RATE)
    return abs((b0 + 2 * b0 * z + b0 * z * z) / ((1 + alpha) - 2 * np.cos(w0) * z + (1 - alpha) * z * z))


def bandpass_noise(length, freq, q):
    noise = np.fft.rfft(random.uniform(-1, 1, length))
    z = np.exp(-2j * np.pi * np.linspace(0, 0.5, len(noise)))
    w0 = 2 * np.pi * freq / RATE
    alpha = np.sin(w0) / (2 * q)
    shape = (alpha - alpha * z * z) / ((1 + alpha) - 2 * np.cos(w0) * z + (1 - alpha) * z * z)
    return np.fft.irfft(noise * abs(shape), length)


class Track:
    def __init__(self, seconds):
        self.sound = np.zeros(round(seconds * RATE))

    def add(self, at, wave):
        # What rings on after the end belongs to the start of the next round.
        place = (round(at * RATE) + np.arange(len(wave))) % len(self.sound)
        np.add.at(self.sound, place, wave)

    def tone(self, at, midi, dur, kind, vol, lp=None, a=0.01, r=0.12):
        t = np.arange(int((dur + r) * RATE)) / RATE
        freq = 440 * 2 ** ((midi - 69) / 12)
        wave = np.zeros(len(t))
        for k in range(1, 2 if kind == "sine" else max(2, int(16000 / freq) + 1)):
            if kind == "triangle":
                part = 0 if k % 2 == 0 else 8 / np.pi ** 2 / k ** 2 * (-1) ** ((k - 1) // 2)
            elif kind == "square":
                part = 0 if k % 2 == 0 else 4 / np.pi / k
            elif kind == "sawtooth":
                part = 2 / np.pi / k * (-1) ** (k + 1)
            else:
                part = 1
            if part:
                wave += part * (lowpass(k * freq, lp) if lp else 1) * np.sin(2 * np.pi * k * freq * t)
        hold = max(a, dur - r)
        end = dur + r * 0.5
        fade = vol * (0.0001 / vol) ** np.clip((t - hold) / (end - hold), 0, 1)
        self.add(at, wave * np.where(t < a, vol * t / a, fade))

    def noise(self, at, dur, vol, freq, q):
        t = np.arange(int(dur * RATE)) / RATE
        self.add(at, bandpass_noise(len(t), freq, q) * vol * (0.0001 / vol) ** (t / dur))

    def kick(self, at):
        t = np.arange(int(0.2 * RATE)) / RATE
        freq = 150 * (45 / 150) ** np.clip(t / 0.12, 0, 1)
        self.add(at, np.sin(2 * np.pi * np.cumsum(freq) / RATE) * 0.5 * 0.0002 ** np.clip(t / 0.18, 0, 1))


def play_step(m, song, chords, step, t, sd):
    bar, st = divmod(step, 8)
    ch, root, style = chords[song["chords"][bar]], song["roots"][bar], song["st"]
    for start, midi, long in song["mel"][bar]:
        if start != st:
            continue
        if style == "breeze":
            m.tone(t, midi, long * sd * .9, "sine", .2, a=.02, r=.25)
            m.tone(t, midi - 12, long * sd * .6, "triangle", .05, 2000, .02, .2)
        elif style == "lull":
            m.tone(t, midi, sd * 1.6, "sine", .16, a=.004, r=.5)
            m.tone(t, midi + 12, sd * .9, "sine", .05, a=.003, r=.4)
        elif style == "bounce":
            m.tone(t, midi, long * sd * .7, "square", .06, 2400, .005, .06)
            m.tone(t, midi, long * sd * .8, "triangle", .1, a=.005, r=.08)
        elif style == "stroll":
            m.tone(t, midi, long * sd * .95, "triangle", .17, 3200, .015, .15)
            m.tone(t, midi + 12, long * sd * .5, "sine", .04, a=.005, r=.2)
        else:
            m.tone(t, midi, long * sd * .9, "square", .075, 2600, .008, .06)
    if style == "breeze":
        if st in (0, 4): m.tone(t, root, sd * 3, "triangle", .22, a=.01, r=.2)
        if st in (3, 7): m.tone(t, root + 7, sd * .9, "triangle", .1, a=.01, r=.1)
        for n in ch:
            if st in (2, 6): m.tone(t, n + 12, sd * .5, "sine", .045, a=.005, r=.12)
            if st == 0: m.tone(t, n, sd * 8, "sine", .04, a=.5, r=.6)
        if st % 2: m.noise(t, .04, .02, 9000, 1)
    elif style == "lull":
        if st == 0: m.tone(t, root, sd * 7, "triangle", .2, a=.05, r=.5)
        if st == 4: m.tone(t, root + 7, sd * 3.5, "triangle", .1, a=.05, r=.4)
        for n in ch:
            if st == 0: m.tone(t, n, sd * 8, "sine", .05, a=.6, r=.8)
        if st % 2 == 0: m.tone(t, ch[(st >> 1) % 3] + 24, sd * .6, "sine", .03, a=.003, r=.3)
    elif style == "bounce":
        m.tone(t, root + [0, 12, 7, 12][st % 4], sd * .6, "triangle", .18, a=.005, r=.06)
        if st in (2, 6):
            for n in ch: m.tone(t, n + 12, sd * .35, "square", .022, 2000, .004, .04)
            m.noise(t, .07, .06, 3000, 1)
        if st % 2: m.noise(t, .03, .03, 9000, 1)
    elif style == "stroll":
        if st in (0, 4): m.tone(t, root, sd * 3.2, "triangle", .24, a=.01, r=.2)
        if st in (2, 6): m.tone(t, root + 7, sd * 1.6, "triangle", .11, a=.01, r=.15)
        for n in ch:
            if st == 0: m.tone(t, n, sd * 8, "sine", .055, a=.35, r=.6)
        m.tone(t, ch[st % 3] + 12, sd * .9, "sine", .05, a=.005, r=.2)
        if st % 2: m.noise(t, .05, .03, 7000, 1)
    else:
        m.tone(t, root + [0, 0, 12, 0, 0, 0, 12, 7][st], sd * .85, "sawtooth", .13, 700, .005, .05)
        if st % 2 == 0: m.kick(t)
        if st in (2, 6): m.noise(t, .12, .16, 2200, .8)
        if st % 2:
            m.noise(t, .04, .06, 8000, 1)
            m.tone(t, ch[(st >> 1) % 3] + 12, sd * .5, "square", .032, 2200, .004, .04)


def save(path, sound, rate):
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(rate), "-ac", "1", "-i", "-",
        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", str(path)],
        input=np.asarray(sound, dtype="<f4").tobytes(), check=True)


if __name__ == "__main__":
    data = json.loads((HERE / "songs.json").read_text())
    for name, song in data["songs"].items():
        sd = 60 / song["bpm"] / 2
        steps = len(song["mel"]) * 8
        track = Track(steps * sd)
        for step in range(steps):
            play_step(track, song, data["chords"], step, step * sd, sd)
        print(f"{name}: {steps * sd:.1f} s, loudest {abs(track.sound).max() * LOUDNESS:.2f}")
        save(OUT / f"{name}.ogg", track.sound * LOUDNESS, RATE)
