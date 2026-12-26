"""Revela as fotos de equipe: preto e branco quente, grão, borda clareada pelo tempo.

    python art_source/base/fotos.py <pasta com os .png de fotos.gd>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "levels", "base", "photos")
SIZE = (384, 288)
rng = np.random.default_rng(3)
os.makedirs(OUT, exist_ok=True)
for name in ("turma", "cacada", "heroi", "dupla"):
    img = Image.open(os.path.join(sys.argv[1], name + ".png")).convert("RGB")
    w, h = img.size
    tall = min(h, int(w * SIZE[1] / SIZE[0]))
    wide = int(tall * SIZE[0] / SIZE[1])
    img = img.crop(((w - wide) // 2, (h - tall) // 2, (w + wide) // 2, (h + tall) // 2)).resize(SIZE, Image.LANCZOS)
    g = np.asarray(img.convert("L")).astype(float) / 255
    low, high = np.percentile(g, 1), np.percentile(g, 99.5)
    g = np.clip((g - low) / (high - low), 0, 1) ** 0.85
    y, x = np.mgrid[-1:1:SIZE[1] * 1j, -1:1:SIZE[0] * 1j]
    g *= 1 - 0.34 * np.clip(x ** 2 + y ** 2 - 0.35, 0, 1)
    g = 0.07 + 0.8 * g + rng.normal(0, 0.035, g.shape)
    tone = np.stack([g * 1.0, g * 0.93, g * 0.82], -1)
    edge = np.minimum(np.minimum(x + 1, 1 - x) * SIZE[0] / 2, np.minimum(y + 1, 1 - y) * SIZE[1] / 2)
    tone = np.where((edge < 12)[..., None], np.array([0.78, 0.74, 0.66]), tone)
    out = Image.fromarray((np.clip(tone, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5))
    out.save(os.path.join(OUT, name + ".jpg"), quality=90)
    print("foto", name)
