"""Recorta os quatro quadros da chama desenhada, alinha as bases e pinta de vermelho.

    python art_source/chamas/preparar.py
"""

import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "heroes", "meteor", "chama.png")
BODY, CORE = np.array([205, 18, 30.0]), np.array([255, 214, 204.0])
SIDE = 256

grey = np.asarray(Image.open(os.path.join(HERE, "chamas.png")).convert("L"), float)
quarter = grey.shape[1] // 4
sheet = Image.new("RGBA", (SIDE * 4, SIDE), (205, 18, 30, 0))
for i in range(4):
    part = grey[:, i * quarter:(i + 1) * quarter]
    rows, cols = np.where((part > 60).any(axis=1))[0], np.where((part > 60).any(axis=0))[0]
    middle, base = (cols[0] + cols[-1]) // 2, rows[-1]
    size = 480
    box = np.zeros((size, size))
    for x in range(size):
        at = middle - size // 2 + x
        if 0 <= at < quarter:
            box[:, x] = part[max(base - size + 8, 0):base + 8, at][-size:]
    core = np.clip((box - 170) / 50, 0, 1)[..., None]
    rgb = BODY * (1 - core) + CORE * core
    alpha = np.clip((box - 30) / 70, 0, 1)[..., None] * 255
    frame = Image.fromarray(np.uint8(np.concatenate([rgb, alpha], axis=2)), "RGBA")
    sheet.paste(frame.resize((SIDE, SIDE), Image.LANCZOS), (i * SIDE, 0))
sheet.save(OUT)
print("chama", sheet.size)
