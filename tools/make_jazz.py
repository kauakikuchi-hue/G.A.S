"""Gera audio/jazz_placeholder.wav: blues de 12 compassos em fa, tudo sintetizado aqui.

Provisorio, ate existir musica de verdade. Uso: python tools/make_jazz.py
"""
import array
import math
import random
import wave

RATE = 22050
BEAT = 60.0 / 126.0
SWING = 2.0 / 3.0
BARS = ["F", "Bb", "F", "F", "Bb", "Bb", "F", "D", "Gm", "C", "F", "C"]
CHORDS = {  # tonica grave (MIDI) e intervalos do acorde com setima
    "F": (41, (0, 4, 7, 10)),
    "Bb": (46, (0, 4, 7, 10)),
    "D": (38, (0, 4, 7, 10)),
    "Gm": (43, (0, 3, 7, 10)),
    "C": (36, (0, 4, 7, 10)),
}
SCALE = (65, 68, 70, 71, 72, 75, 77, 80)  # blues em fa
TOTAL = int(len(BARS) * 4 * BEAT * RATE)
mix = [0.0] * TOTAL
rng = random.Random(5)


def freq(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def add(beat, length, tone):
    """Soma um som; o que passa do fim volta ao comeco, para a emenda nao aparecer."""
    start = int(beat * BEAT * RATE)
    for i in range(int(length * RATE)):
        mix[(start + i) % TOTAL] += tone(i / RATE)


def bass(note):
    w = math.tau * freq(note)
    return lambda t: 0.34 * math.exp(-t * 4.5) * min(t * 200, 1) * (
        math.sin(w * t) + 0.45 * math.sin(2 * w * t) + 0.15 * math.sin(3 * w * t))


def piano(note):
    w = math.tau * freq(note)
    return lambda t: 0.06 * math.exp(-t * 7) * min(t * 300, 1) * (
        math.sin(w * t) + 0.5 * math.sin(2 * w * t) + 0.25 * math.sin(4 * w * t))


def sax(note, length):
    w = math.tau * freq(note)

    def tone(t):
        env = min(t * 25, 1) * min((length - t) * 18, 1)
        p = w * t + 0.12 * math.sin(math.tau * 5.2 * t) * min(t * 3, 1)
        return 0.085 * env * sum(math.sin(k * p) / k for k in range(1, 6))
    return tone


def cymbal(level, decay):
    last = [0.0]

    def tone(t):
        now = rng.uniform(-1, 1)
        high = now - last[0]
        last[0] = now
        return level * high * math.exp(-t * decay)
    return tone


for bar, name in enumerate(BARS):
    at = bar * 4
    root, steps = CHORDS[name]
    following = CHORDS[BARS[(bar + 1) % len(BARS)]][0]
    walk = [root, root + steps[1], root + steps[2], following + rng.choice((-1, 1))]
    for i, note in enumerate(walk):
        add(at + i, 0.5, bass(note))
        add(at + i, 0.22, cymbal(0.05, 16))
        if i % 2:
            add(at + i + SWING, 0.16, cymbal(0.035, 22))
            add(at + i, 0.05, cymbal(0.09, 70))
    for hit in (0.0, 1 + SWING):
        for step in steps[1:]:
            add(at + hit, 0.5, piano(root + 24 + step))
    if bar % 4 != 3:  # a cada quatro compassos o sax respira
        pos, idx = SWING * rng.randint(0, 1), rng.randint(2, 5)
        while pos < 3.4:
            size = rng.choice((1 / 3, SWING, 1.0))
            idx = max(0, min(len(SCALE) - 1, idx + rng.choice((-2, -1, 1, 1, -1, 2))))
            add(at + pos, size * BEAT * 0.95, sax(SCALE[idx], size * BEAT * 0.95))
            pos += size + rng.choice((0, 0, 1 / 3))

peak = max(abs(s) for s in mix)
samples = array.array("h", (int(s / peak * 26000) for s in mix))
with wave.open("audio/jazz_placeholder.wav", "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(samples.tobytes())
print(f"{TOTAL / RATE:.1f} s, {len(samples) * 2 // 1024} KB")
