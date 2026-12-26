"""Repinta a folha de cores das garrafas do Kenney para a paleta do jogo: preto, cinza, roxo e vermelho.

    python art_source/superficies/garrafas.py
"""

import colorsys
import os

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SOURCE = os.path.join(ROOT, "third_party", "kenney_food", "Textures", "colormap.png")
OUT = os.path.join(ROOT, "levels", "lobby", "props", "garrafas.png")


def paint(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s < 0.18:
        h, s = 0.76, 0.05
    elif 0.22 < h < 0.55:
        # Vidro verde vira roxo profundo.
        h, s, v = 0.765, min(s * 1.0, 0.72), v * 0.62
    elif h < 0.05 or h > 0.9:
        h, s, v = 0.972, 0.88, v * 0.72
    elif s < 0.62 or v < 0.5:
        # Marrom vira cinza-escuro.
        h, s, v = 0.76, 0.10, v * 0.55
    else:
        # Laranja e amarelo viram vermelho.
        h, s, v = 0.972, 0.86, v * 0.78
    return tuple(int(c * 255) for c in colorsys.hsv_to_rgb(h, s, v))


image = Image.open(SOURCE).convert("RGBA")
done = {}
pixels = []
for r, g, b, a in image.getdata():
    if (r, g, b) not in done:
        done[(r, g, b)] = paint(r, g, b)
    pixels.append((*done[(r, g, b)], a))
image.putdata(pixels)
image.save(OUT)
print("garrafas", image.size, len(done), "cores")
