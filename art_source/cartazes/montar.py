"""Corta a borda, põe o letreiro na fonte do jogo e grava os cartazes do clube.

    python art_source/cartazes/montar.py

As figuras vieram do gerador de imagens do Codex, sem nenhuma letra (pedidos em p_cartaz_*.txt).
"""

import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "levels", "lobby", "posters")
HEAVY = os.path.join(ROOT, "ui", "style", "gas_heavy.ttf")
PAPER = (207, 203, 210)
RED = (190, 26, 48)
POSTERS = {
    "shark": ("SHARK", "AO VIVO, SE ELE QUISER"),
    "meteoro": ("METEORO", "SÓ DESCE COM CACHÊ"),
    "quickstep": ("QUICKSTEP", "JÁ FOI EMBORA"),
}
rng = np.random.default_rng(7)


def ink(size, draw_text, color, art):
    """Letra impressa: falha onde o papel é áspero, como o resto da tinta."""
    mask = Image.new("L", size, 0)
    draw_text(ImageDraw.Draw(mask))
    a = np.asarray(mask, float) / 255
    grain = rng.random((size[1] // 2, size[0] // 2))
    grain = np.asarray(Image.fromarray(np.uint8(grain * 255)).resize(size, Image.BICUBIC), float) / 255
    a *= np.where(grain > 0.86, 0.35, 1.0)
    return np.asarray(art, float) * (1 - a[..., None]) + np.array(color, float) * a[..., None]


for name, (title, line) in POSTERS.items():
    source = os.path.join(HERE, "cartaz_%s.png" % name)
    if not os.path.exists(source):
        print(name, "sem original")
        continue
    art = Image.open(source).convert("RGB")
    w, h = art.size
    art = art.crop((int(w * 0.022), int(h * 0.015), int(w * 0.978), int(h * 0.985))).resize((768, 1152), Image.LANCZOS)
    size = 128
    while ImageFont.truetype(HEAVY, size).getlength(title) > 768 * 0.86:
        size -= 2
    big, small = ImageFont.truetype(HEAVY, size), ImageFont.truetype(HEAVY, 34)
    base = 1152 - 88
    art = Image.fromarray(np.uint8(ink(art.size, lambda d: d.text((384, base), title, 255, big, "ms"), PAPER, art)))
    art = Image.fromarray(np.uint8(ink(art.size, lambda d: d.text((384, base + 50), line, 255, small, "ms"), RED, art)))
    art.save(os.path.join(OUT, name + ".jpg"), quality=90)
    print(name, size)
