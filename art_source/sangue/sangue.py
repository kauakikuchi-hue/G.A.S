"""Respingos de sangue da kill cam: 16 desenhos numa folha de 4 x 4, feitos só com código.

Cada ponto guarda a altura do líquido: 0,5 é a borda. O shader usa a altura para o recorte, o
brilho e o crescimento da mancha. Linhas 1 e 2: manchas no chão; 3: gotas voando, com a cabeça
à direita; 4: golfadas.

    python art_source/sangue/sangue.py
"""

import os

import numpy as np
from PIL import Image

OUT = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "..", "ui", "kill_cam", "gore", "sangue.png"
)
CELL = 256
rng = np.random.default_rng(12)
axis = (np.arange(CELL) + 0.5) / CELL * 2.0 - 1.0
X, Y = np.meshgrid(axis, axis)


def wobble(size, freq):
    """Ruído macio, para nenhuma borda sair redonda demais."""
    out = np.zeros((2, CELL, CELL))
    for _ in range(7):
        kx, ky = rng.uniform(-freq, freq, 2)
        px, py = rng.uniform(0, 2 * np.pi, 2)
        out[0] += np.sin(kx * X + ky * Y + px)
        out[1] += np.sin(ky * X - kx * Y + py)
    return out * size / 7.0


def melt(shapes, soft):
    """Junta gotas (x0, y0, r0, x1, y1, r1) como líquido: distância até a borda, negativa dentro."""
    warp = wobble(0.05, 9.0)
    px, py = X + warp[0], Y + warp[1]
    total = np.zeros_like(X)
    for x0, y0, r0, x1, y1, r1 in shapes:
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((px - x0) * dx + (py - y0) * dy) / (dx * dx + dy * dy + 1e-9), 0.0, 1.0)
        away = np.hypot(px - x0 - dx * t, py - y0 - dy * t) - (r0 + (r1 - r0) * t)
        total += np.exp(-away / soft)
    return -soft * np.log(total + 1e-30)


def height(away):
    inside = 0.5 + 0.5 * (1.0 - np.exp(np.minimum(away, 0.0) / 0.075))
    outside = 0.5 * np.exp(-np.maximum(away, 0.0) / 0.02)
    # Some antes da borda da célula, para não vazar para a vizinha.
    rim = np.clip((1.0 - np.maximum(np.abs(X), np.abs(Y))) / 0.05, 0.0, 1.0)
    return np.where(away < 0.0, inside, outside) * rim


def drop(a, d, r, long=0.0):
    """Gota solta, esticada para longe do centro."""
    c, s = np.cos(a), np.sin(a)
    return (d * c, d * s, r, (d + long) * c, (d + long) * s, r * 0.6)


def splat(stretch):
    shapes = []
    for _ in range(9):
        a = rng.uniform(0, 2 * np.pi)
        d = rng.uniform(0.0, 0.26)
        x, y = d * np.cos(a) * stretch, d * np.sin(a)
        r = rng.uniform(0.09, 0.19)
        shapes.append((x, y, r, x * 1.15, y * 1.15, r * 0.9))
    count = rng.integers(7, 11)
    for i in range(count):
        a = 2 * np.pi * (i + rng.uniform(-0.45, 0.45)) / count
        lean = 1.0 if stretch == 1.0 else 0.6 + 0.5 * abs(np.cos(a))
        reach = rng.choice([0.42, 0.55, 0.78], p=[0.45, 0.35, 0.2]) * rng.uniform(0.9, 1.1) * lean
        root = rng.uniform(0.045, 0.085)
        neck = rng.uniform(0.008, 0.02)
        c, s = np.cos(a), np.sin(a)
        shapes.append((0.2 * c, 0.2 * s, root, reach * c, reach * s, neck))
        bulb = neck + rng.uniform(0.012, 0.035)
        shapes.append(drop(a, reach, bulb, 0.03))
        if rng.random() < 0.55:
            shapes.append(drop(a, min(reach + rng.uniform(0.1, 0.18), 0.88), bulb * 0.7, 0.05))
    for _ in range(14):
        shapes.append(
            drop(rng.uniform(0, 2 * np.pi), rng.uniform(0.48, 0.86), rng.uniform(0.007, 0.022), 0.04)
        )
    return height(melt(shapes, 0.03))


def streak(beads):
    head = rng.uniform(0.12, 0.17)
    bend = rng.uniform(-0.1, 0.1)
    shapes = [(0.6, 0.0, head, 0.42, bend * 0.2, head * 0.75)]
    shapes.append((0.45, bend * 0.2, head * 0.7, -0.1, bend, head * 0.24))
    shapes.append((-0.1, bend, head * 0.24, -0.55, bend * 0.4, 0.008))
    for i in range(beads):
        x = -0.55 - 0.32 * (i + 0.5) / max(beads, 1)
        shapes.append((x, bend * 0.4 + rng.uniform(-0.04, 0.04), 0.03, x - 0.03, bend * 0.4, 0.015))
        x = rng.uniform(-0.5, 0.3)
        y = rng.choice([-1, 1]) * rng.uniform(0.16, 0.3)
        shapes.append((x, y, rng.uniform(0.012, 0.035), x - 0.06, y, 0.008))
    return height(melt(shapes, 0.02))


def gush():
    shapes = []
    for _ in range(9):
        a = rng.uniform(0, 2 * np.pi)
        d = rng.uniform(0.1, 0.38)
        b = a + rng.uniform(-1.2, 1.2)
        shapes.append(
            (d * np.cos(a), d * np.sin(a), rng.uniform(0.07, 0.13), 0.3 * np.cos(b), 0.3 * np.sin(b), 0.06)
        )
    for _ in range(8):
        a = rng.uniform(0, 2 * np.pi)
        reach = rng.uniform(0.55, 0.82)
        mid, bend = 0.42, a + rng.uniform(-0.35, 0.35)
        x, y = mid * np.cos(a), mid * np.sin(a)
        shapes.append((0.2 * np.cos(a), 0.2 * np.sin(a), 0.08, x, y, 0.035))
        shapes.append((x, y, 0.035, reach * np.cos(bend), reach * np.sin(bend), 0.014))
        shapes.append(drop(bend, reach, rng.uniform(0.02, 0.045), 0.03))
    away = melt(shapes, 0.02)
    # Furos: o líquido esticado se rasga.
    for _ in range(3):
        a = rng.uniform(0, 2 * np.pi)
        d = rng.uniform(0.08, 0.34)
        hole = rng.uniform(0.04, 0.09) - np.hypot((X - d * np.cos(a)) * 0.7, Y - d * np.sin(a))
        away = np.maximum(away, hole)
    return height(away)


cells = [splat(1.0) for _ in range(5)] + [splat(1.5) for _ in range(3)]
cells += [streak(b) for b in (1, 2, 3, 0)] + [gush() for _ in range(4)]
rows = [np.hstack(cells[i : i + 4]) for i in range(0, 16, 4)]
sheet = (np.clip(np.vstack(rows), 0, 1) * 255).astype(np.uint8)
Image.fromarray(sheet, "L").save(os.path.abspath(OUT), optimize=True)
print(OUT, sheet.shape)
