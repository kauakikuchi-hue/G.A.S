"""Imagem das lâmpadas em volta da sala, que só aparece refletida em vidro, couro e metal.

A luz ambiente e o fundo da fase não mudam: ver levels/surface/reflexos.tres.

    python art_source/corpos/reflexos.py
"""

import os

import numpy as np

WIDE, TALL = 256, 128
GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


rise = (90 - (np.arange(TALL) + 0.5) / TALL * 180)[:, None]
turn = (np.arange(WIDE) / WIDE * 2 * np.pi)[None, :]
light = 0.03 + 0.10 * smooth(0, 90, rise) + np.zeros((TALL, WIDE))
# Parede clara na altura dos olhos, fila de luminárias embaixo dela e o anel do teto.
light += 0.22 * smooth(-75, -50, rise) * (1 - smooth(-20, -8, rise))
row = smooth(-40, -30, rise) * (1 - smooth(-22, -12, rise))
light += 1.9 * row * smooth(-0.2, 0.7, np.sin(turn * 4))
ring = smooth(26, 32, rise) * (1 - smooth(48, 56, rise))
light += 2.6 * ring * smooth(0.15, 0.55, np.sin(turn * 6))
color = light[..., None] * np.array([1.0, 0.97, 1.06])

# Formato Radiance (.hdr), sem compressão: três bases e um expoente comum por ponto.
_, exponent = np.frexp(color.max(2))
scaled = color / (2.0 ** exponent)[..., None] * 256
pixels = np.dstack([np.clip(scaled, 0, 255), exponent + 128]).astype(np.uint8)
path = os.path.join(GAME, "levels", "surface", "reflexos.hdr")
with open(path, "wb") as out:
    out.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n" % (TALL, WIDE))
    out.write(pixels.tobytes())
print("GRAVADO", path, os.path.getsize(path))
