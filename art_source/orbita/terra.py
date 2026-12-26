"""A Terra da chegada do Meteoro: reduz a foto da NASA e desenha as nuvens por código.

    python art_source/orbita/terra.py caminho/world.topo.bathy.200407.3x5400x2700.jpg
"""

import os
import sys

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "heroes", "meteor")
W, H = 1536, 768
rng = np.random.default_rng(5)
table = rng.random((32, 32, 32))


def noise(p):
    """Ruído suave no espaço: na esfera, não tem emenda nem amassa nos polos."""
    i = np.floor(p).astype(int)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.abs(1 - dx - f[..., 0]) * np.abs(1 - dy - f[..., 1]) * np.abs(1 - dz - f[..., 2])
                out = out + w * table[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
    return out


def cloud(p, octaves):
    total, size, power = 0, 1.0, 0.5
    for _ in range(octaves):
        total = total + noise(p * size + 11.0) * power
        size, power = size * 2.07, power * 0.52
    return total


photo = Image.open(sys.argv[1]).convert("RGB").resize((2048, 1024), Image.LANCZOS)
photo.save(os.path.join(OUT, "terra.jpg"), quality=88)

lon = (np.arange(W) + 0.5) / W * 2 * np.pi
lat = (0.5 - (np.arange(H) + 0.5) / H) * np.pi
LON, LAT = np.meshgrid(lon, lat)
ball = np.stack([np.cos(LAT) * np.cos(LON), np.sin(LAT) * 1.7, np.cos(LAT) * np.sin(LON)], -1)
# O vento entorta: cada ponto lê a nuvem de um lugar vizinho.
bend = np.stack([cloud(ball * 2.2 + k * 7.0, 4) for k in range(3)], -1) - 0.5
sky = cloud(ball * 3.0 + bend * 2.6, 7)
belt = 0.06 * np.cos(LAT * 6.0)
sky = np.clip((sky + belt - 0.5) / 0.24, 0, 1) ** 1.3
Image.fromarray((sky * 255).astype(np.uint8), "L").save(os.path.join(OUT, "nuvens.jpg"), quality=86)
