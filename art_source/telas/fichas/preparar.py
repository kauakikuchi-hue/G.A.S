"""Passa as ilustrações das fichas para `ui/paper/cards/`, no tamanho do jogo e sem o número do capacete
de quem morreu (a baixa pode ser de qualquer um)."""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent.parent / "ui" / "paper" / "cards"
# Onde está o número, em pixels do original: esquerda, topo, direita, base.
NUMBERS = {"recruta": (480, 240, 625, 400), "pensao": (690, 655, 815, 805)}

for path in sorted(HERE.glob("*.jpg")):
    image = cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)
    if path.stem in NUMBERS:
        x0, y0, x1, y1 = NUMBERS[path.stem]
        part = cv2.cvtColor(image[y0:y1, x0:x1], cv2.COLOR_BGR2GRAY)
        mask = np.zeros(image.shape[:2], np.uint8)
        mask[y0:y1, x0:x1] = cv2.dilate(np.uint8(part > 140) * 255, np.ones((13, 13)))
        clean = cv2.inpaint(image, mask, 9, cv2.INPAINT_TELEA)
        # O miolo do remendo recebe o grão do papel de volta.
        grain = np.random.default_rng(4).normal(0, 7, image.shape[:2])[..., None]
        clean = np.where(mask[..., None] > 0, np.clip(clean + grain, 0, 255), clean).astype(np.uint8)
        image = clean
    # O pé fica escuro: ali moram as letras.
    rows = np.linspace(0, 1, image.shape[0])[:, None, None]
    fade = np.clip((rows - 0.655) / 0.05, 0, 1)
    image = (image * (1 - fade) + np.array([20, 15, 17]) * fade).astype(np.uint8)
    rgb = Image.fromarray(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))
    rgb.resize((512, 768), Image.LANCZOS).save(OUT / f"{path.stem}.jpg", quality=90)
