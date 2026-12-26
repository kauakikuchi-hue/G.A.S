"""Folhas do gerador de imagens -> peças de efeito em systems/combat/fx/.

A cor vira branco e cinza; a transparência guarda a distância até a borda, para o jogo
apagar a peça de fora para dentro, como tinta secando (FxArt.erode).

    python art_source/efeitos/preparar.py
"""

import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "systems", "combat", "fx")
rng = np.random.default_rng(7)

# folha: (colunas, linhas, [(nome, largura, altura, giro em graus)])
SHEETS = {
    "cortes": (1, 3, [("corte_1", 512, 128, 0), ("corte_2", 512, 128, 0), ("corte_3", 512, 128, 0)]),
    "impactos": (
        2,
        2,
        [("impacto_1", 256, 256, 0), ("impacto_2", 256, 256, 0), ("impacto_3", 256, 256, 0)]
        + [("onda", 512, 512, 0)],
    ),
    "estilhacos": (
        3,
        2,
        [(f"lasca_{i}", 128, 128, 0) for i in (1, 2, 3)]
        + [("lasca_4", 128, 128, 0), ("poeira_1", 192, 192, 0), ("poeira_2", 192, 192, 0)],
    ),
    "claroes": (
        2,
        2,
        # O jogo aponta para -Z, que é o alto da imagem.
        [(f"clarao_{i}", 192, 256, 90) for i in (1, 2, 3)] + [("rastro", 64, 512, 90)],
    ),
}


def piece(cell, width, height, turn, square):
    """Recorta pela tinta, gira e devolve branco e cinza com a distância na transparência."""
    ink = cell > 60
    ink = ndimage.binary_opening(ink, iterations=1)
    rows, cols = np.where(ink.any(1))[0], np.where(ink.any(0))[0]
    cut = cell[rows[0] : rows[-1] + 1, cols[0] : cols[-1] + 1]
    if square:
        side = max(cut.shape)
        full = np.zeros((side, side), cut.dtype)
        y, x = (side - cut.shape[0]) // 2, (side - cut.shape[1]) // 2
        full[y : y + cut.shape[0], x : x + cut.shape[1]] = cut
        cut = full
    image = Image.fromarray(cut)
    if turn:
        image = image.rotate(turn, expand=True)
    image = image.resize((width - 4, height - 4), Image.LANCZOS)
    tone = np.zeros((height, width), np.float32)
    tone[2:-2, 2:-2] = np.asarray(image, np.float32) / 255.0
    ink = tone > 0.24
    deep = ndimage.distance_transform_edt(ink)
    deep = deep / max(deep.max(), 1.0)
    grain = ndimage.gaussian_filter(rng.random(tone.shape), 2.2)
    grain = (grain - grain.min()) / (grain.max() - grain.min())
    alpha = np.where(ink, 0.25 + 0.75 * np.clip(0.55 * deep**0.6 + 0.45 * grain, 0, 1), 0.0)
    grey = np.where(tone > 0.75, 1.0, 0.62)
    # A cor continua fora da tinta, senão a borda fica escura.
    near = ndimage.distance_transform_edt(~ink, return_distances=False, return_indices=True)
    grey = grey[tuple(near)]
    out = np.dstack([grey, grey, grey, alpha])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


os.makedirs(OUT, exist_ok=True)
for sheet, (columns, lines, names) in SHEETS.items():
    data = np.asarray(Image.open(os.path.join(HERE, sheet + ".png")).convert("L"))
    high, wide = data.shape[0] // lines, data.shape[1] // columns
    for i, (name, width, height, turn) in enumerate(names):
        y, x = (i // columns) * high, (i % columns) * wide
        keep_shape = not name.startswith(("corte", "rastro", "clarao"))
        piece(data[y : y + high, x : x + wide], width, height, turn, keep_shape).save(
            os.path.join(OUT, name + ".png"), optimize=True
        )
        print(name)
