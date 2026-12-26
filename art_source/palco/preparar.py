"""Prepara o fundo impresso das mortes: papel quase branco, tinta mais escura. O jogo dá a cor.

    python art_source/palco/preparar.py
"""

import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "ui", "kill_cam", "palco.jpg")
grey = np.asarray(Image.open(os.path.join(HERE, "palco.png")).convert("L"), float)
ink, paper = np.percentile(grey, 12), np.percentile(grey, 88)
flat = np.clip((grey - ink) / (paper - ink), -0.25, 1.15)
image = Image.fromarray(np.uint8(np.clip(172 + flat * 72, 0, 255))).resize((1600, 900), Image.LANCZOS)
image.save(OUT, quality=90)
print("palco", image.size, round(ink), round(paper))
