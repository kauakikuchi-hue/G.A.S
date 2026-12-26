"""Prepara as imagens geradas para o jogo. Lê os originais desta pasta e grava as versões finais.

    python art_source/superficies/preparar.py

- Superfícies cinza viram "relevo de tinta": média no cinza médio, para o jogo pintar por cima com a
  cor de cada andar. As coloridas (carne, papel, veludo) mantêm a cor.
- Manchas largas saem, porque denunciariam a repetição. O preparo mede a emenda e avisa.
"""

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SIZE = 1024
# nome: (pasta, cinza?, contraste)
SURFACES = {
    "piso": ("levels/surface", True, 1.5),
    "parede": ("levels/surface", True, 1.0),
    "azulejo": ("levels/surface", True, 1.0),
    "laca": ("levels/surface", True, 0.45),
    "aco": ("ui/style", True, 0.8),
    "carne": ("levels/surface", False, 1.0),
    "papel": ("levels/surface", False, 1.0),
    "veludo": ("levels/surface", False, 1.0),
}


def flatten(a):
    """Tira manchas muito largas, que denunciariam a repetição."""
    small = Image.fromarray(np.uint8(np.clip(a.mean(axis=2), 0, 255))).resize((8, 8), Image.BOX)
    tiled = np.tile(np.asarray(small, float), (3, 3))
    wide = Image.fromarray(np.float32(tiled)).resize((a.shape[1] * 3, a.shape[0] * 3), Image.BICUBIC)
    h, w = a.shape[:2]
    low = np.asarray(wide)[h:2 * h, w:2 * w]
    return a * (low.mean() / np.maximum(low, 1.0))[..., None] ** 0.7


def seam(a):
    """Quanto a emenda salta em relação ao miolo da imagem."""
    inner = np.abs(np.diff(a, axis=1)).mean()
    return np.abs(a[:, 0] - a[:, -1]).mean() / inner, np.abs(a[0] - a[-1]).mean() / inner


def main(names):
    for name in names:
        source = os.path.join(HERE, name + ".png")
        if not os.path.exists(source):
            print(name, "sem original")
            continue
        folder, grey, contrast = SURFACES[name]
        a = np.asarray(Image.open(source).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS), float)
        before = seam(a)
        if name != "azulejo":
            a = flatten(a)
        if grey:
            tone = a.mean(axis=2)
            tone = 128.0 * (tone / tone.mean()) ** contrast
            a = np.repeat(tone[..., None], 3, axis=2)
            a *= 128.0 / a.mean()
        out = os.path.join(ROOT, folder, name + ".jpg")
        Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(out, quality=90)
        print("%-8s emenda antes %.2f/%.2f depois %.2f/%.2f media %s" % (
            name, *before, *seam(a), a.mean(axis=(0, 1)).round()))


main(sys.argv[1:] or SURFACES)
