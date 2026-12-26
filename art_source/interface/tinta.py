"""Recorta a pincelada gerada e a grava como máscara branca com transparência; o jogo dá a cor.

    python art_source/interface/tinta.py
"""

import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "ui", "style", "tinta.png")
dark = 255 - np.asarray(Image.open(os.path.join(HERE, "tinta.png")).convert("L"), float)
dark = np.clip((dark - 60) / 135, 0, 1)
rows, cols = np.where(dark.max(axis=1) > 0.5)[0], np.where(dark.max(axis=0) > 0.5)[0]
dark = dark[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
alpha = Image.fromarray(np.uint8(dark * 255)).resize((1024, 160), Image.LANCZOS)
image = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
image.putalpha(alpha)
image.save(OUT)
print("tinta", image.size)
