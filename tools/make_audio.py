"""Monta os sons e a música do jogo em audio/. Uso: python tools/make_audio.py [sfx|ui|meteor|music|amb]

Efeitos: camadas dos pacotes do Kenney (CC0) em KENNEY/, com o que faltava sintetizado aqui.
Música e ambientes: sintetizados aqui, sem nada de terceiros. Precisa de numpy, scipy e ffmpeg.
"""
import pathlib
import subprocess
import sys
import zipfile

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt

RATE = 44100
ROOT = pathlib.Path(__file__).resolve().parent.parent
PACKS = {
    "impact": "kenney_impact-sounds.zip",
    "interface": "kenney_interface-sounds.zip",
    "scifi": "kenney_sci-fi-sounds.zip",
}
rng = np.random.default_rng(7)
_files = {}


# ---------- ferramentas ----------
def source(pack, name):
    """Um arquivo do Kenney, em mono."""
    if pack not in _files:
        box = zipfile.ZipFile(ROOT / "KENNEY" / PACKS[pack])
        _files[pack] = {pathlib.PurePath(n).stem: box.read(n) for n in box.namelist()
                        if n.endswith(".ogg")}
    out = subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(RATE),
         "-f", "f32le", "pipe:1"],
        input=_files[pack][name], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).astype(float)


def pitch(x, factor):
    return resample_poly(x, 100, max(1, round(100 * factor)))


def cut(x, seconds, fade=0.03, curve=1):
    x = x[: int(seconds * RATE)].copy()
    n = min(len(x), int(fade * RATE))
    x[-n:] *= np.linspace(1, 0, n) ** curve
    return x


def band(x, low=None, high=None):
    if low:
        x = sosfilt(butter(2, low, "high", fs=RATE, output="sos"), x)
    if high:
        x = sosfilt(butter(2, high, "low", fs=RATE, output="sos"), x)
    return x


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * RATE))


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def mix(*layers):
    """Camadas (som, dB, atraso em segundos)."""
    size = max(int(at * RATE) + len(x) for x, _, at in layers)
    out = np.zeros(size)
    for x, db, at in layers:
        i = int(at * RATE)
        out[i:i + len(x)] += unit(x) * 10 ** (db / 20)
    return out


def felt(x):
    """Altura que o ouvido sente: peso A na janela de 50 ms mais forte, em dB."""
    n = max(len(x), 4096)
    f2 = np.maximum(np.fft.rfftfreq(n, 1 / RATE), 1) ** 2
    curve = 1.2589 * 12194 ** 2 * f2 ** 2 / (
        (f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    heard = np.fft.irfft(np.fft.rfft(x, n) * curve, n)
    size = int(0.05 * RATE)
    power = np.convolve(heard ** 2, np.ones(size) / size, "same").max()
    return 10 * np.log10(power + 1e-12)


def sharp_share(x):
    """Quanto da energia fica acima de 2 kHz, onde o som começa a doer."""
    power = np.abs(np.fft.rfft(x)) ** 2
    return power[np.fft.rfftfreq(len(x), 1 / RATE) >= 2000].sum() / power.sum()


def save(path, x, peak=0.89, quality=5):
    write(path, x / (np.max(np.abs(x)) + 1e-9) * peak, quality)


def write(path, x, quality=5):
    file = ROOT / "audio" / path
    file.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else 2
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac",
         str(channels), "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", str(quality), str(file)],
        input=x.astype(np.float32).tobytes(), check=True)
    print(path, f"{len(x) / RATE:.2f}s")


# ---------- efeitos ----------
def bips(notes, size=0.075, gap=0.02, shape="square"):
    out = []
    for f in notes:
        x = t(size)
        w = np.sin(2 * np.pi * f * x)
        if shape == "square":
            w = np.tanh(3 * w)
        out += [w * np.minimum(x * 300, 1) * np.minimum((size - x) * 200, 1),
                np.zeros(int(gap * RATE))]
    return band(np.concatenate(out), 200, 6000)


def gunshot(body, tail, crack):
    """Estalo seco, corpo grave e cauda curta."""
    x = t(tail)
    snap = band(noise(tail), 1800) * np.exp(-x * crack)
    boom = np.sin(2 * np.pi * (body * x + 60 * (1 - np.exp(-x * 40)) / 40)) * np.exp(-x * 22)
    air = band(noise(tail), 150, 1400) * np.exp(-x * (5.0 / tail))
    return mix((snap, 0, 0), (boom, -2, 0), (air, -9, 0.004))


def growl(seconds, base, rough):
    x = t(seconds)
    env = np.minimum(x * 9, 1) * np.minimum((seconds - x) * 4, 1)
    f = base * (1 + 0.35 * np.sin(np.pi * x / seconds))
    phase = 2 * np.pi * np.cumsum(f * (1 + 0.05 * np.sin(2 * np.pi * 27 * x))) / RATE
    saw = sum(np.sin(k * phase) / k for k in range(1, 14))
    return band(np.tanh(2.2 * saw * (1 + rough * band(noise(seconds), None, 90) * 14)), 50, 2600) * env


def swoosh(seconds, top):
    x = t(seconds)
    env = np.sin(np.pi * x / seconds) ** 2
    dark = band(noise(seconds), 300, 1200)
    bright = band(noise(seconds), 1200, top)
    return env * (dark * (1 - x / seconds) + bright * x / seconds * 1.4)


def sfx():
    k = source
    for i in range(4):
        save(f"sfx/hit_{i}.ogg", cut(mix(
            (k("impact", f"impactPunch_medium_00{i}"), 0, 0),
            (k("impact", f"impactSoft_medium_00{i}"), -4, 0.006),
            (band(noise(0.03), 2500) * np.exp(-t(0.03) * 160), -9, 0)), 0.32))
        save(f"sfx/step_{i}.ogg", cut(k("impact", f"footstep_concrete_00{i}"), 0.25), 0.7)
        save(f"sfx/step_wood_{i}.ogg", cut(k("impact", f"footstep_wood_00{i}"), 0.25), 0.7)
    for i in range(3):
        save(f"sfx/heavy_{i}.ogg", cut(mix(
            (k("impact", f"impactPunch_heavy_00{i}"), 0, 0),
            (pitch(k("impact", f"impactPlate_heavy_00{i}"), 0.8), -8, 0.004),
            (k("scifi", "lowFrequency_explosion_000"), -5, 0)), 0.6, 0.25))
        save(f"sfx/slam_{i}.ogg", cut(mix(
            (pitch(k("impact", f"impactSoft_heavy_00{i}"), 0.75), 0, 0),
            (k("impact", f"impactMining_00{i}"), -8, 0.008),
            (k("scifi", "lowFrequency_explosion_001"), -4, 0)), 0.7, 0.3))
        save(f"sfx/swing_{i}.ogg", swoosh(0.2 + 0.02 * i, 5200 - 500 * i), 0.7)
        save(f"sfx/block_{i}.ogg", cut(mix(
            (k("impact", f"impactMetal_heavy_00{i}"), 0, 0),
            (k("impact", f"impactPlate_medium_00{i}"), -5, 0)), 0.45, 0.2))
        save(f"sfx/pistol_{i}.ogg", gunshot(120 + 6 * i, 0.32, 70))
        save(f"sfx/rifle_{i}.ogg", gunshot(95 + 6 * i, 0.26, 95))
        save(f"sfx/hurt_{i}.ogg", cut(mix(
            (k("impact", f"impactSoft_heavy_00{i}"), 0, 0),
            (growl(0.16, 150 + 12 * i, 0.4), -9, 0.01)), 0.32, 0.1))
        save(f"sfx/coin_{i}.ogg", cut(pitch(k("impact", f"impactGlass_light_00{i}"), 1.35), 0.3), 0.6)
        save(f"sfx/crate_{i}.ogg", cut(mix(
            (k("impact", f"impactWood_heavy_00{i}"), 0, 0),
            (k("impact", f"impactMetal_light_00{i}"), -7, 0.05)), 0.5, 0.2))
    for i in range(2):
        save(f"sfx/sniper_{i}.ogg", cut(mix(
            (gunshot(62 + 6 * i, 0.7, 55), 0, 0),
            (k("scifi", f"explosionCrunch_00{i}"), -9, 0.01)), 0.9, 0.5))
        save(f"sfx/blast_{i}.ogg", cut(mix(
            (k("scifi", f"explosionCrunch_00{i + 2}"), 0, 0),
            (k("scifi", f"lowFrequency_explosion_00{i}"), -2, 0)), 1.3, 0.6))
    # Um aviso por tipo de ataque, sempre igual: dá para reconhecer de ouvido.
    save("sfx/warn_slam.ogg", mix((bips([392, 523]), 0, 0), (growl(0.24, 70, 0.4), -5, 0)), 0.8)
    save("sfx/warn_lunge.ogg", mix((bips([330, 330, 330], 0.045), 0, 0),
                                   (growl(0.22, 110, 0.5), -5, 0)), 0.8)
    save("sfx/warn_pounce.ogg", mix((bips([440, 659, 880], 0.05, 0.01), 0, 0),
                                    (growl(0.22, 150, 0.6), -7, 0)), 0.8)
    save("sfx/warn_shot.ogg", mix((bips([1320], 0.16, 0, "sine"), 0, 0),
                                  (bips([1980], 0.05, 0), -8, 0.12)), 0.8)
    save("sfx/alarm.ogg", mix((bips([523, 392], 0.2, 0.02), 0, 0)), 0.8)
    save("sfx/roar.ogg", mix((growl(1.1, 72, 1.0), 0, 0), (growl(1.0, 109, 0.8), -6, 0.05),
                             (pitch(k("scifi", "slime_000"), 0.6), -8, 0.1)))
    x = t(0.9)
    hiss = band(noise(0.9), 600, 5200) * np.sin(np.pi * x / 0.9) ** 0.7
    save("sfx/gas.ogg", mix((hiss, 0, 0), (growl(0.8, 48, 0.3), -7, 0.05),
                            (cut(k("scifi", "forceField_001"), 0.8, 0.3), -6, 0)))
    save("sfx/reload.ogg", mix((k("impact", "impactMetal_light_001"), 0, 0),
                               (k("interface", "switch_003"), -3, 0.07)), 0.8)
    save("sfx/heal.ogg", k("interface", "confirmation_001"), 0.8)
    save("sfx/laser.ogg", cut(k("scifi", "laserLarge_002"), 0.6, 0.2), 0.8)
    save("sfx/tear.ogg", cut(mix((k("scifi", "slime_001"), 0, 0),
                                 (k("impact", "impactSoft_heavy_004"), -3, 0)), 0.8, 0.3), 0.85)
    brass = [(0.0, (60,), 0.16), (0.17, (65,), 0.16), (0.34, (69,), 0.16),
             (0.52, (65, 69, 72, 77), 1.0)]
    save("sfx/fanfare.ogg", mix(*[(horn(n, size, 8), 0, at) for at, notes, size in brass
                                  for n in notes]), 0.85)


def ui():
    """Menus, ordens, senha e porta: batidas gravadas em madeira, lata e metal, sem apito.

    Cada linha: som, altura sentida no jogo e o maior volume pedido no código. Mover é o mais
    baixo e comprar o mais alto; nenhum passa do tiro da pistola do jogador (perto de -28).
    """
    def hit(name, low=None, high=None):
        x = source("impact", name)
        return band(x, low, high) if low or high else x

    rows = {
        "ui_move": (cut(hit("impactWood_light_000", 90, 2600), 0.09, curve=2), -40, -12),
        "ui_ok": (cut(mix((hit("impactWood_medium_002"), 0, 0),
                          (hit("impactGeneric_light_002", None, 2400), -7, 0.004)),
                      0.18, curve=2), -34, -8),
        "ui_back": (cut(mix((pitch(hit("impactWood_medium_001"), 0.85), 0, 0),
                            (hit("footstep_carpet_000", None, 1500), -5, 0)),
                        0.18, curve=2), -36, -8),
        "click": (cut(mix((hit("impactTin_medium_002"), 0, 0),
                          (hit("impactMetal_medium_002", None, 2600), -8, 0.012)),
                      0.14, curve=2), -30, 0),
        "order": (cut(mix((hit("impactGeneric_light_001", 150, 2200), 0, 0),
                          (hit("footstep_carpet_001", None, 1800), -6, 0.05)),
                      0.2, curve=2), -37, -6),
        "buy": (cut(mix((hit("impactPlank_medium_004"), 0, 0),
                        (hit("impactMetal_medium_004", 200, 3000), -9, 0.05),
                        (hit("impactMetal_medium_001", 200, 3000), -11, 0.10)),
                    0.32, 0.1, 2), -31, -5),
        "code_ok": (cut(mix((hit("impactTin_medium_004"), 0, 0),
                            (hit("impactMetal_heavy_003"), -3, 0.09),
                            (hit("impactBell_heavy_000", None, 1800), -12, 0.09)),
                        0.6, 0.35, 2), -31, -5),
        "code_bad": (cut(mix((hit("impactTin_medium_000"), 0, 0),
                             (pitch(hit("impactTin_medium_000"), 0.8), -1, 0.11)),
                         0.3, 0.08, 2), -33, -10),
        "door": (cut(mix((hit("impactMetal_heavy_004"), 0, 0),
                         (hit("impactPlate_heavy_001", None, 1800), -5, 0.10),
                         (pitch(hit("impactMetal_heavy_001"), 0.7), -3, 0.26)),
                     0.75, 0.3, 2), -29, -6),
    }
    for name, (x, level, call) in rows.items():
        x = unit(x) * 10 ** ((level - call - felt(unit(x))) / 20)
        peak, sharp = np.abs(x).max(), sharp_share(x)
        if level > -29 or sharp > 0.1 or peak > 0.95:
            sys.exit(f"{name} dói ou estoura: {level} dB, {sharp:.0%} agudo, pico {peak:.2f}")
        write(f"sfx/{name}.ogg", x)


def meteor():
    """A chegada do Meteoro: o chamado, os olhos abrindo, a queda e o impacto."""
    call = bips([1175, 1175, 1568], 0.075, 0.035, "sine")
    save("sfx/hero_call.ogg", mix((call, 0, 0), (call, -11, 0.14), (call, -19, 0.28)), 0.75)
    x = t(1.1)
    glow = sum(np.sin(2 * np.pi * f * x + i) for i, f in enumerate([440, 554, 659, 988])) * (
        np.minimum(x * 14, 1) * np.exp(-x * 3.2))
    save("sfx/hero_wake.ogg", mix((glow, 0, 0), (swoosh(0.35, 7000), -8, 0)), 0.75)
    x = t(3.0)
    wind = band(noise(3.0), 120, 900) * (0.15 + (x / 3.0) ** 2)
    rumble = np.sin(2 * np.pi * np.cumsum(34 + 26 * (x / 3.0) ** 2) / RATE) * (x / 3.0)
    fire = band(noise(3.0), 1500, 5200) * band(noise(3.0), None, 14) * 40 * (x / 3.0) ** 2
    save("sfx/meteor_fall.ogg", cut(mix((wind, 0, 0), (rumble, -2, 0), (fire, -12, 0)), 3.0, 0.04), 0.9)
    x = t(3.4)
    boom = np.sin(2 * np.pi * (30 * x + 55 * (1 - np.exp(-x * 9)) / 9)) * np.exp(-x * 1.5)
    dust = band(noise(3.4), 60, 700) * np.exp(-x * 1.7)
    snap = band(noise(0.25), 900) * np.exp(-t(0.25) * 30)
    save("sfx/meteor_hit.ogg", cut(mix(
        (np.tanh(2.5 * boom), 0, 0), (dust, -4, 0.02), (snap, -5, 0),
        (source("scifi", "explosionCrunch_003"), -6, 0), (source("scifi", "lowFrequency_explosion_001"), -3, 0.05)),
        3.4, 1.2), 0.95)


# ---------- ambientes ----------
def looped(x, fade=1.0):
    """Emenda o fim no começo sem degrau."""
    n = int(fade * RATE)
    head = x[:n] * np.sqrt(np.linspace(0, 1, n)) + x[-n:] * np.sqrt(np.linspace(1, 0, n))
    return np.concatenate([head, x[n:-n]])


def hum(seconds, notes):
    x = t(seconds)
    return sum(a * np.sin(2 * np.pi * f * x + 0.3 * np.sin(2 * np.pi * 0.21 * x)) for f, a in notes)


def scatter(bed, sounds, count, db):
    for _ in range(count):
        s = unit(sounds[rng.integers(len(sounds))]) * 10 ** ((db - rng.uniform(0, 8)) / 20)
        i = rng.integers(RATE, len(bed) - len(s) - RATE)
        bed[i:i + len(s)] += s
    return bed


def drip(f):
    x = t(0.22)
    return np.sin(2 * np.pi * (f * x + 500 * x ** 2)) * np.exp(-x * 26) * np.minimum(x * 500, 1)


def amb():
    s = 21.0
    air = unit(band(noise(s), 60, 420)) * 0.22
    drops = [drip(f) for f in (700, 900, 1150)]
    metal = [band(pitch(source("impact", f"impactMetal_heavy_00{i}"), 0.5), None, 900)
             for i in range(3)]
    save("ambience/concrete.ogg",
         looped(scatter(air + 0.10 * hum(s, [(55, 1), (110, .5), (165, .2)]), metal, 5, -14)), 0.5, 3)
    save("ambience/water.ogg", looped(scatter(scatter(
        air * 0.8 + unit(band(noise(s), 500, 1800)) * 0.05, drops, 30, -10), metal, 3, -18)), 0.5, 3)
    x = t(s)
    beat = np.exp(-((x % 1.05) / 0.07) ** 2) + 0.7 * np.exp(-(((x - 0.24) % 1.05) / 0.07) ** 2)
    slime = [band(pitch(source("scifi", f"slime_00{i}"), 0.5), None, 1200) for i in range(2)]
    save("ambience/flesh.ogg", looped(scatter(
        air * 0.7 + 0.5 * beat * np.sin(2 * np.pi * 46 * x), slime, 9, -14)), 0.5, 3)
    chirps = [cut(source("scifi", f"computerNoise_00{i}"), 0.9, 0.3) for i in range(4)]
    save("ambience/lab.ogg", looped(scatter(
        air * 0.6 + 0.08 * hum(s, [(120, 1), (240, .6), (480, .15)]), chirps, 6, -22)), 0.5, 3)
    train = unit(band(noise(s), 30, 160)) * (0.25 + 0.35 * np.sin(np.pi * x / s) ** 4)
    save("ambience/tunnel.ogg", looped(scatter(air * 0.8 + train, drops + metal, 12, -15)), 0.5, 3)


# ---------- música ----------
BEAT = 60.0 / 126.0
SWING = 2.0 / 3.0


class Track:
    """Compassos em laço; o que passa do fim volta ao começo."""

    def __init__(self, bars):
        self.size = int(bars * 4 * BEAT * RATE)
        self.data = np.zeros((self.size, 2))

    def add(self, beat, x, gain, pan=0.0):
        i = (int(beat * BEAT * RATE) + np.arange(len(x))) % self.size
        angle = (pan + 1) * np.pi / 4
        np.add.at(self.data[:, 0], i, x * gain * np.cos(angle))
        np.add.at(self.data[:, 1], i, x * gain * np.sin(angle))

    def room(self, seconds, wet):
        """Eco de sala, também em laço."""
        out = self.data.copy()
        x = np.arange(self.size) / RATE
        for side in range(2):
            tail = rng.normal(0, 1, self.size) * np.exp(-x * 6.9 / seconds)
            tail = band(tail, 250, 5200)
            tail /= np.sqrt(np.sum(tail ** 2))
            far = np.fft.irfft(np.fft.rfft(self.data[:, side]) * np.fft.rfft(tail), self.size)
            out[:, side] += wet * far
        return out


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def bass(note, size=0.6):
    x = t(size)
    w = 2 * np.pi * hz(note)
    thump = band(noise(size), 80, 900) * np.exp(-x * 60)
    return (np.sin(w * x) + 0.45 * np.sin(2 * w * x) * np.exp(-x * 5)
            + 0.18 * np.sin(3 * w * x) * np.exp(-x * 9) + 0.4 * thump) * np.exp(-x * 3.6) \
        * np.minimum(x * 250, 1) * np.minimum((size - x) * 30, 1)


def keys(note, size=0.9, soft=7.0):
    x = t(size)
    w = 2 * np.pi * hz(note)
    out = sum(np.sin(k * w * (1 + 0.0004 * k * k) * x) / k ** 1.5 * np.exp(-x * (soft + k)) for k in range(1, 8))
    return out * np.minimum(x * 400, 1) * np.minimum((size - x) * 20, 1)


def vibes(note, size=1.8):
    x = t(size)
    w = 2 * np.pi * hz(note)
    return (np.sin(w * x) + 0.3 * np.sin(3.93 * w * x) * np.exp(-x * 14)) * np.exp(-x * 2.4) \
        * (1 + 0.25 * np.sin(2 * np.pi * 5.5 * x)) * np.minimum(x * 500, 1) * np.minimum((size - x) * 20, 1)


def horn(note, size, bite=6, vibrato=0.12):
    x = t(size)
    phase = 2 * np.pi * hz(note) * x + vibrato * np.sin(2 * np.pi * 5.2 * x) * np.minimum(x * 3, 1)
    env = np.minimum(x * 30, 1) * np.minimum((size - x) * 22, 1)
    out = sum(np.sin(k * phase) / k * np.minimum(env * bite / k, 1) for k in range(1, 10))
    breath = band(noise(size), 1500, 6000) * 0.05
    return (out + breath) * env


def ride(decay=9.0):
    x = t(0.5)
    ring = sum(np.sin(2 * np.pi * f * x) for f in (3270, 4410, 5230, 6890)) * 0.12
    return band(noise(0.5), 6000) * np.exp(-x * decay) + ring * np.exp(-x * 14)


def brush(size=0.18):
    x = t(size)
    return band(noise(size), 1500, 7500) * np.sin(np.pi * x / size)


def kick():
    x = t(0.3)
    return np.sin(2 * np.pi * (48 * x + 5 * (1 - np.exp(-x * 45)))) * np.exp(-x * 13)


def snare():
    x = t(0.24)
    return band(noise(0.24), 1200, 9000) * np.exp(-x * 20) + 0.6 * np.sin(2 * np.pi * 190 * x) * np.exp(-x * 28)


CHORDS = {
    "F": (41, (0, 4, 7, 10)), "Bb": (46, (0, 4, 7, 10)), "D": (38, (0, 4, 7, 10)),
    "Gm": (43, (0, 3, 7, 10)), "C": (36, (0, 4, 7, 10)),
}


def club():
    """Blues em fá, 24 compassos: um chorus de sax e um de piano e vibrafone."""
    form = ["F", "Bb", "F", "F", "Bb", "Bb", "F", "D", "Gm", "C", "F", "C"] * 2
    scale = (65, 68, 70, 71, 72, 75, 77, 80, 82)
    tr = Track(len(form))
    for bar, name in enumerate(form):
        at = bar * 4
        root, steps = CHORDS[name]
        after = CHORDS[form[(bar + 1) % len(form)]][0]
        for i, note in enumerate([root, root + steps[1], root + steps[2], after + rng.choice((-1, 1))]):
            tr.add(at + i, bass(note), 0.42 + 0.03 * rng.random(), -0.1)
            tr.add(at + i, ride(), 0.07, 0.45)
            tr.add(at + i, brush(), 0.05, -0.35)
            if i % 2:
                tr.add(at + i + SWING, ride(14), 0.045, 0.45)
                tr.add(at + i, snare(), 0.05, -0.2)
        for hit in ((0.0, 1 + SWING), (SWING, 2.0), (1.0, 2 + SWING))[bar % 3]:
            for step in steps[1:]:
                tr.add(at + hit, keys(root + 24 + step), 0.075, -0.4)
        if bar % 4 == 3:
            continue
        pos, idx = SWING * rng.integers(0, 2), int(rng.integers(2, 6))
        while pos < 3.4:
            size = rng.choice((1 / 3, SWING, 1.0))
            idx = int(np.clip(idx + rng.choice((-2, -1, 1, 1, -1, 2)), 0, len(scale) - 1))
            if bar < 12:
                tr.add(at + pos, horn(scale[idx], size * BEAT * 0.95, 4), 0.085, 0.15)
            else:
                tr.add(at + pos, vibes(scale[idx] + 12, 1.2), 0.11, 0.3)
            pos += size + rng.choice((0, 0, 1 / 3))
    return tr.room(1.1, 0.35)


# Missão: fá menor, 16 compassos, três faixas do mesmo tamanho que somam.
DARK = [("Fm", 41, (0, 3, 7, 10))] * 4 + [("Db", 37, (0, 4, 7, 11))] * 2 + [("C", 36, (0, 4, 7, 10))] * 2 \
    + [("Fm", 41, (0, 3, 7, 10))] * 2 + [("Bbm", 34, (0, 3, 7, 10))] * 2 + [("Gdim", 43, (0, 3, 6, 10))] * 2 \
    + [("C", 36, (0, 4, 7, 10))] * 2


def mission_base():
    tr = Track(16)
    motif = [(0.0, 72), (1 + SWING, 71), (2.0, 68), (3 + SWING, 65)]
    for bar, (_, root, steps) in enumerate(DARK):
        at = bar * 4
        tr.add(at, bass(root, 1.4), 0.5)
        tr.add(at + 2 + SWING, bass(root + steps[2], 0.5), 0.3)
        for i in range(4):
            tr.add(at + i, brush(0.26), 0.035, 0.4 if i % 2 else -0.4)
        if bar % 2 == 0:
            for step in steps:
                tr.add(at + 1, keys(root + 12 + step, 2.2, 1.6), 0.05, -0.3)
        if bar % 4 in (1, 2):
            for beat, note in motif[: 2 + bar % 3]:
                tr.add(at + beat, vibes(note), 0.085, 0.4)
    return tr.room(2.6, 0.7)


def mission_fight():
    tr = Track(16)
    for bar, (_, root, steps) in enumerate(DARK):
        at = bar * 4
        riff = [0, 0, steps[1], steps[2], 0, steps[3], steps[2], steps[1]]
        for i, step in enumerate(riff):
            beat = i // 2 + (SWING if i % 2 else 0)
            tr.add(at + beat, bass(root + step, 0.32), 0.42)
            tr.add(at + beat, ride(16), 0.05, 0.4)
        for beat in (0, 1 + SWING, 2):
            tr.add(at + beat, kick(), 0.5)
        for beat in (1, 3):
            tr.add(at + beat, snare(), 0.26, 0.08)
        if bar % 4 == 3:
            for i in range(6):
                tr.add(at + 2 + i / 3, snare(), 0.10 + 0.03 * i, 0.3 - 0.1 * i)
        if bar % 2:
            for beat in (SWING, 2 + SWING):
                for step in steps[1:]:
                    tr.add(at + beat, keys(root + 24 + step, 0.4, 9), 0.08, -0.35)
    return tr.room(0.8, 0.22)


def mission_final():
    tr = Track(16)
    line = [77, 76, 77, 80, 79, 75, 72, 71]
    for bar, (_, root, steps) in enumerate(DARK):
        at = bar * 4
        for beat in (0, SWING, 2 + SWING):
            for n, step in enumerate(steps):
                tr.add(at + beat, horn(root + 24 + step, 0.2, 9, 0.0), 0.085, -0.5 + 0.33 * n)
        for i in range(4):
            tr.add(at + i, kick(), 0.34)
        if bar % 4 < 3:
            for i in range(2):
                tr.add(at + 1 + i * 1.5, horn(line[(bar * 2 + i) % 8], 0.62, 8), 0.12, 0.25)
    return tr.room(1.2, 0.3)


def music():
    save("music/club.ogg", club(), 0.8)
    save("music/mission_base.ogg", mission_base(), 0.7)
    save("music/mission_fight.ogg", mission_fight(), 0.7)
    save("music/mission_final.ogg", mission_final(), 0.6)


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["sfx", "ui", "meteor", "amb", "music"]
    for name in wanted:
        {"sfx": sfx, "ui": ui, "meteor": meteor, "amb": amb, "music": music}[name]()
