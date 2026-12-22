"""Makes the small sound effects in assets/sounds. Run: python3 tools/make_sounds.py"""
import math, random, struct, wave, pathlib

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sounds"


def save(name, samples):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))


def tone(f0, f1, dur, vol=0.6, power=2.0):
    out, phase, n = [], 0.0, int(dur * RATE)
    for i in range(n):
        x = i / n
        phase += 2 * math.pi * (f0 + (f1 - f0) * x) / RATE
        env = min(1, i / 90) * (1 - x) ** power
        out.append((math.sin(phase) + 0.25 * math.sin(2 * phase)) * env * vol)
    return out


def mix(parts):
    total = [0.0] * max(int(t * RATE) + len(s) for t, s in parts)
    for t, s in parts:
        start = int(t * RATE)
        for i, v in enumerate(s):
            total[start + i] += v
    return total


random.seed(4)
OUT.mkdir(parents=True, exist_ok=True)
save("chime", mix([(i * 0.09, tone(f, f, 0.55, 0.3, 3)) for i, f in enumerate([659, 784, 988, 1319])]))
save("throw", tone(500, 760, 0.12, 0.45))


def crunch():
    n, out, low = int(0.11 * RATE), [], 0.0
    for i in range(n):
        low += (random.uniform(-1, 1) - low) * 0.35
        out.append(low * (1 - i / n) ** 2 * 1.1)
    return out


save("munch", mix([(0, crunch()), (0, tone(260, 150, 0.1, 0.35)), (0.22, crunch()), (0.22, tone(240, 140, 0.1, 0.35)), (0.44, crunch()), (0.44, tone(220, 130, 0.1, 0.3))]))
save("crack", mix([(0, [v * 0.8 for v in crunch()]), (0.02, tone(700, 300, 0.06, 0.3))]))
save("land", tone(180, 90, 0.16, 0.6))
save("hatch", mix([(i * 0.08, tone(f, f, 0.5, 0.28, 3)) for i, f in enumerate([523, 659, 784, 1047])]))
save("bright", mix([(i * 0.08, tone(f, f, 0.45, 0.28, 3)) for i, f in enumerate([587, 740, 880])]))
save("dark", mix([(i * 0.1, tone(f, f, 0.5, 0.32, 3)) for i, f in enumerate([262, 220, 175])]))
save("coin", mix([(0, tone(988, 988, 0.08, 0.3)), (0.07, tone(1319, 1319, 0.3, 0.3, 3))]))
save("click", tone(620, 720, 0.05, 0.3))
save("poof", tone(420, 180, 0.18, 0.4))


def air(seconds, power):
    """Air that rushes past, louder and louder."""
    n, out, low = int(seconds * RATE), [], 0.0
    for i in range(n):
        x = i / n
        low += (random.uniform(-1, 1) - low) * (0.15 + 0.4 * x)
        out.append(low * x ** power * min(1, (1 - x) * 12))
    return out


def smack():
    n, out = int(0.12 * RATE), []
    for i in range(n):
        out.append(random.uniform(-1, 1) * (1 - i / n) ** 6 * 0.6)
    return out


save("swish", [v * 0.8 for v in air(0.26, 1.5)])
save("slap", mix([(0, smack()), (0, tone(240, 110, 0.16, 0.5)), (0.01, tone(900, 500, 0.04, 0.2))]))
