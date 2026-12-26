"""Monta os sons da base em audio/sfx/base_*.ogg, com as ferramentas de tools/make_audio.py.

Uso: python art_source/base/sons.py. Batidas do pacote Impact do Kenney (CC0); água e vapor sintetizados.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools"))
import make_audio as m  # noqa: E402


def hit(name, seconds=0.4, factor=1.0):
    return m.cut(m.pitch(m.source("impact", name), factor), seconds, 0.08)


def water(seconds, low, high, wobble):
    x = m.t(seconds)
    slow = 1 + 0.35 * np.sin(2 * np.pi * wobble * x) + 0.2 * np.sin(2 * np.pi * wobble * 2.7 * x + 1)
    return m.band(m.noise(seconds), low, high) * slow


def flush():
    x = m.t(2.1)
    rush = water(2.1, 160, 1700, 5.0) * np.minimum(x * 7, 1) * np.exp(-np.maximum(x - 0.7, 0) * 2.4)
    swirl = m.band(m.noise(2.1), 90, 420) * np.exp(-((x - 1.0) / 0.42) ** 2)
    return m.mix((hit("impactMetal_light_001", 0.2, 0.8), -9, 0), (rush, -2, 0.08), (swirl, -4, 0.08))


def steam():
    x = m.t(1.7)
    return water(1.7, 420, 2300, 9.0) * np.minimum(x * 14, 1) * np.exp(-x * 1.7)


def shower():
    return m.looped(water(4.0, 500, 2600, 0.5), 0.8)


def wah(first, syllables, seed):
    """Voz de discussão sem palavra: um trombone com surdina, uma sílaba por "uá"."""
    dice = np.random.default_rng(seed)
    parts, at = [], 0.0
    for i in range(syllables):
        long = dice.uniform(0.13, 0.24) if i < syllables - 1 else dice.uniform(0.26, 0.36)
        x = m.t(long)
        k = x / long
        f = first * dice.uniform(0.86, 1.18) * (1 + 0.1 * np.sin(np.pi * k) - 0.09 * k)
        turn = 2 * np.pi * np.cumsum(f) / m.RATE
        # A mão que abre e fecha a surdina: o brilho sobe e desce dentro da sílaba.
        mouth = 330 + 780 * np.sin(np.pi * k) ** 1.4
        wave = sum(np.exp(-((n * f - mouth) / 420) ** 2) * np.sin(n * turn) for n in range(1, 13))
        wave = wave + 0.5 * np.sin(turn)
        parts.append((wave * np.sin(np.pi * k) ** 0.5, dice.uniform(-3, 0), at))
        at += long * dice.uniform(0.85, 1.1)
    return m.mix(*parts)


def bubble(at, f, long=0.09):
    x = m.t(long)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * x / long)) / m.RATE) * np.sin(np.pi * x / long) ** 2, -3, at


def gulp():
    return m.mix(*[bubble(0.02 + 0.3 * i, 190 - 12 * i, 0.12) for i in range(3)],
                 *[bubble(0.1 + 0.3 * i, 120, 0.1) for i in range(3)])


def growl(seconds, f0, f1, rough, low, high, seed):
    """Garganta: um tom grave que treme, com sopro por cima."""
    x = m.t(seconds)
    k = x / seconds
    dice = np.random.default_rng(seed)
    shake = np.interp(x, np.linspace(0, seconds, int(seconds * 45) + 2),
                      dice.uniform(1 - rough, 1 + rough, int(seconds * 45) + 2))
    turn = 2 * np.pi * np.cumsum((f0 + (f1 - f0) * k) * shake) / m.RATE
    tone = sum(np.sin(n * turn) / n ** 0.8 for n in range(1, 11))
    return m.band(tone + 0.7 * m.noise(seconds) * shake, low, high) * np.sin(np.pi * k) ** 0.45


def splat(seed):
    dice = np.random.default_rng(seed)
    x = m.t(0.5)
    wet = m.band(m.noise(0.5), 220, 1900) * np.exp(-x * 9) * (1 + 0.6 * np.sin(2 * np.pi * 27 * x))
    drops = [bubble(dice.uniform(0.04, 0.34), dice.uniform(260, 520), 0.05) for _ in range(7)]
    return m.mix((wet, 0, 0), *[(w, -8, at) for w, _, at in drops])


def snore():
    x = m.t(1.0)
    breath = m.band(m.noise(1.3), 300, 1100) * np.sin(np.pi * m.t(1.3) / 1.3) ** 2
    return m.mix((growl(1.0, 74, 62, 0.16, 90, 700, 5) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * x)), 0, 0),
                 (breath, -13, 1.15))


def band_stop():
    """A banda tropeça: o piano bate junto e o sopro escorrega para baixo."""
    x = m.t(0.8)
    slide = 2 * np.pi * np.cumsum(233 * 2 ** (-0.75 * (x / 0.8) ** 1.6)) / m.RATE
    horn = sum(np.sin(n * slide) / n ** 1.2 for n in range(1, 8)) * np.exp(-x * 2.4) * np.minimum(x * 60, 1)
    y = m.t(0.9)
    keys = sum(np.sin(2 * np.pi * f * y) for f in (110, 116.5, 146.8, 155.6, 207.7)) * np.exp(-y * 5)
    return m.mix((horn, -2, 0.03), (m.band(keys, 80, 1600), -4, 0), (hit("impactPlate_light_001", 0.5, 0.6), -13, 0.05))


def swish():
    x = m.t(0.62)
    return m.band(m.noise(0.62), 260, 1500) * np.sin(np.pi * x / 0.62) ** 1.6 * (1 + 0.3 * np.sin(2 * np.pi * 13 * x))


def tap():
    x = m.t(4.2)
    return water(4.2, 420, 1900, 3.0) * np.minimum(x * 5, 1) * np.minimum((4.2 - x) * 3, 1)


SOUNDS = {
    "base_target_0": lambda: m.mix((hit("impactPlate_light_000", 0.45, 0.8), 0, 0),
                                   (hit("impactWood_light_000", 0.2, 0.9), -6, 0)),
    "base_target_1": lambda: m.mix((hit("impactPlate_light_002", 0.45, 0.76), 0, 0),
                                   (hit("impactWood_light_002", 0.2, 0.9), -6, 0)),
    "base_knock_0": lambda: m.mix((hit("impactWood_medium_001", 0.22, 0.95), 0, 0),
                                  (hit("impactTin_medium_001", 0.2, 0.7), -9, 0)),
    "base_knock_1": lambda: m.mix((hit("impactWood_medium_003", 0.22, 0.92), 0, 0),
                                  (hit("impactTin_medium_003", 0.2, 0.7), -9, 0)),
    "base_pipe_0": lambda: hit("impactMetal_heavy_000", 0.4, 0.75),
    "base_pipe_1": lambda: hit("impactMetal_heavy_002", 0.4, 0.68),
    "base_pipe_2": lambda: hit("impactMetal_heavy_003", 0.4, 0.8),
    "base_dart_0": lambda: m.mix((hit("impactWood_light_001", 0.16, 1.05), 0, 0),
                                 (hit("impactPunch_medium_001", 0.12, 1.1), -8, 0)),
    "base_dart_1": lambda: m.mix((hit("impactWood_light_003", 0.16, 1.0), 0, 0),
                                 (hit("impactPunch_medium_002", 0.12, 1.1), -8, 0)),
    "base_toast": lambda: m.mix((hit("impactGlass_light_001", 0.5, 0.8), 0, 0),
                                (hit("impactGlass_light_003", 0.5, 0.72), -4, 0.07),
                                (hit("impactGlass_light_000", 0.5, 0.86), -7, 0.13)),
    "base_flush": flush,
    "base_steam": steam,
    "base_shower": shower,
    **{"base_wah_%d" % i: (lambda i=i: wah((118, 146, 131, 162, 108)[i], (4, 3, 5, 4, 3)[i], 11 + i)) for i in range(5)},
    "base_gulp": gulp,
    "base_burp": lambda: growl(0.55, 105, 78, 0.2, 90, 900, 3),
    "base_retch_0": lambda: growl(0.62, 150, 92, 0.24, 140, 1500, 8),
    "base_retch_1": lambda: growl(0.5, 132, 98, 0.28, 140, 1500, 9),
    "base_splat_0": lambda: splat(21),
    "base_splat_1": lambda: splat(22),
    "base_punch_0": lambda: hit("impactPunch_medium_000", 0.3, 0.86),
    "base_punch_1": lambda: hit("impactPunch_medium_003", 0.3, 0.82),
    "base_punch_2": lambda: hit("impactPunch_heavy_001", 0.32, 0.95),
    "base_shove": lambda: hit("impactSoft_medium_001", 0.3, 0.9),
    "base_whiff": lambda: swish()[: int(0.34 * m.RATE)] * np.linspace(1, 0, int(0.34 * m.RATE)) ** 0.5,
    "base_fall": lambda: m.mix((hit("impactSoft_heavy_002", 0.45, 0.72), 0, 0),
                               (hit("impactWood_medium_002", 0.3, 0.7), -7, 0.03)),
    "base_snore": snore,
    "base_band_stop": band_stop,
    "base_mop": swish,
    "base_tap": tap,
}

# Sem nome na linha de comando faz todos.
for name, make in SOUNDS.items():
    if sys.argv[1:] and not any(name.startswith(want) for want in sys.argv[1:]):
        continue
    wave = m.band(make(), 60, 5200)
    m.save("sfx/%s.ogg" % name, wave, 0.7)
    print("   agudo %.2f" % m.sharp_share(wave))
