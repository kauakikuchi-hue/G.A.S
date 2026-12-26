"""Móveis do bar da base. Rodar com o Blender:

    blender -b --factory-startup --python art_source/base/moveis_bar.py

As medidas que o clube já usa não mudam: tampo do balcão a 0,873 m, mesa a 0,54 m, assento a 0,36 m.
"""

import math
import os
import random
import sys

import bmesh

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403

random.seed(5)


# Balcão de 7 m: couro em gomos na frente, tampo de pedra, friso e apoio de pé de latão
LONG = 7.0
box((LONG, 0.56, 0.74), (0, 0.06, 0.43), "madeira", 0.01)
box((LONG - 0.06, 0.5, 0.08), (0, 0.05, 0.04), "preto", 0)
for i in range(7):
    x = -3.0 + i
    for k in range(6):
        box((0.137, 0.07, 0.52), (x - 0.3475 + 0.139 * k, -0.235, 0.42), "couro", 0.028, None, 2)
for i in range(8):
    x = -3.5 + i
    x = min(max(x, -3.46), 3.46)
    box((0.08, 0.1, 0.72), (x, -0.24, 0.44), "madeira", 0.012)
    box((0.03, 0.012, 0.52), (x, -0.293, 0.42), "latao", 0.004)
box((LONG, 0.09, 0.05), (0, -0.25, 0.715), "madeira", 0.012)
box((LONG - 0.1, 0.03, 0.022), (0, -0.335, 0.782), "luz_quente", 0)
box((LONG + 0.1, 0.9, 0.065), (0, 0.0, 0.8405), "pedra", 0.016, None, 2)
box((LONG + 0.106, 0.012, 0.03), (0, -0.45, 0.838), "latao", 0.004)
rod([(-LONG / 2 + 0.1, -0.47, 0.16), (LONG / 2 - 0.1, -0.47, 0.16)], 0.022, "latao", 10)
for i in range(8):
    x = min(max(-3.5 + i, -3.38), 3.38)
    rod([(x, -0.24, 0.12), (x, -0.47, 0.16)], 0.013, "latao", 6)
export("bar_counter")


# Garrafas
SHAPES = {
    "vinho": [(0.036, 0.0), (0.04, 0.012), (0.04, 0.19), (0.034, 0.222), (0.014, 0.262), (0.0135, 0.33), (0.017, 0.334),
              (0.017, 0.35)],
    "uisque": [(0.05, 0.0), (0.054, 0.012), (0.054, 0.165), (0.044, 0.195), (0.017, 0.212), (0.017, 0.262)],
    "bojuda": [(0.034, 0.0), (0.062, 0.03), (0.066, 0.075), (0.052, 0.125), (0.02, 0.165), (0.017, 0.25), (0.022, 0.256)],
    "alta": [(0.032, 0.0), (0.035, 0.01), (0.035, 0.23), (0.016, 0.27), (0.014, 0.35)],
}
GLASS = ("garrafa_ambar", "garrafa_vinho", "garrafa_roxa", "garrafa_ambar", "garrafa_clara", "garrafa_verde")


def bottle(x, y, z, shape, mat, size=1.0):
    lines = [(r * size, h * size) for r, h in SHAPES[shape]]
    sides = 8 if shape == "uisque" else 10
    lathe(lines, (x, y, z), mat, sides)
    wide, low, high = {"vinho": (0.041, 0.06, 0.15), "uisque": (0.055, 0.045, 0.13), "bojuda": (0.067, 0.055, 0.085),
                       "alta": (0.036, 0.07, 0.17)}[shape]
    if mat != "garrafa_clara" or shape != "bojuda":
        lathe([(wide * size, low * size), (wide * size, high * size)], (x, y, z), "papel", sides, None, True)
    top = lines[-1]
    lathe([(top[0] * 1.15, 0.0), (top[0] * 1.15, 0.03 * size)], (x, y, z + top[1]), "latao" if len(mat) % 2 else "ferro", 8)


def row(x0, x1, y, z, tall):
    """Garrafas em fileira, por marca: três ou quatro iguais, depois outra."""
    x = x0
    while x < x1 - 0.05:
        shape, mat = random.choice(list(SHAPES)), random.choice(GLASS)
        size = tall / SHAPES[shape][-1][1] * random.uniform(0.9, 1.0)
        step = SHAPES[shape][1][0] * size * 2 + 0.03
        for _ in range(random.randint(2, 4)):
            if x + step / 2 > x1:
                break
            bottle(x + step / 2, y + random.uniform(-0.012, 0.012), z, shape, mat, size)
            x += step
        x += 0.02


# Fundo do bar, 7,4 m: armário e três vãos acesos por trás, com três fileiras de garrafas cada
box((7.4, 0.42, 0.84), (0, -0.21, 0.45), "madeira", 0.012)
box((7.34, 0.38, 0.06), (0, -0.2, 0.03), "preto", 0)
for i in range(10):
    x = -3.33 + 0.74 * i
    box((0.66, 0.025, 0.66), (x, -0.425, 0.47), "madeira", 0.012)
    box((0.5, 0.02, 0.5), (x, -0.436, 0.47), "madeira", 0.014)
    lathe([(0.02, 0), (0.024, 0.02), (0.012, 0.03)], (x + (0.27 if i % 2 == 0 else -0.27), -0.44, 0.5), "latao", 8,
          [("X", 90)])
box((7.5, 0.47, 0.05), (0, -0.225, 0.895), "pedra", 0.012, None, 2)
for bay in (-1, 0, 1):
    x = bay * 2.42
    box((2.28, 0.02, 1.26), (x, -0.02, 1.55), "luz_fundo", 0)
    for z in (1.33, 1.74):
        box((2.28, 0.25, 0.028), (x, -0.135, z), "madeira", 0.006)
        box((2.28, 0.01, 0.03), (x, -0.263, z), "latao", 0.003)
    for z, tall in ((0.92, 0.35), (1.344, 0.34), (1.754, 0.33)):
        row(x - 1.1, x + 1.1, -0.17, z, tall)
for x in (-3.63, -1.21, 1.21, 3.63):
    box((0.14, 0.32, 1.3), (x, -0.16, 1.57), "madeira", 0.016)
    box((0.17, 0.35, 0.06), (x, -0.17, 0.95), "latao", 0.01)
    box((0.17, 0.35, 0.06), (x, -0.17, 2.16), "latao", 0.01)
box((7.52, 0.42, 0.16), (0, -0.21, 2.27), "madeira", 0.02)
box((7.56, 0.45, 0.03), (0, -0.215, 2.2), "latao", 0.006)
box((7.62, 0.48, 0.05), (0, -0.23, 2.37), "madeira", 0.014)
export("bar_back")


# Mesa de cabaré: tampo com cinta de latão e o abajur aceso no meio
def table(name, wide):
    lathe([(wide - 0.02, 0.488), (wide, 0.5), (wide, 0.528), (wide - 0.012, 0.54)], (0, 0, 0), "madeira_clara", 28)
    lathe([(wide + 0.002, 0.5), (wide + 0.006, 0.505), (wide + 0.006, 0.524), (wide + 0.002, 0.529)], (0, 0, 0), "latao", 28,
          None, True)
    lathe([(wide * 0.52, 0.0), (wide * 0.52, 0.018), (wide * 0.2, 0.05), (0.036, 0.1), (0.032, 0.42), (0.1, 0.488)],
          (0, 0, 0), "ferro", 18)
    lathe([(0.085, 0.54), (0.085, 0.552), (0.022, 0.575), (0.014, 0.6), (0.014, 0.7)], (0, 0, 0), "latao", 14)
    lathe([(0.17, 0.655), (0.165, 0.67), (0.085, 0.86), (0.08, 0.862)], (0, 0, 0), "luz_abajur", 18, None, True)
    lathe([(0.075, 0.845), (0.0, 0.85)], (0, 0, 0), "luz_quente", 14, None, True)
    lathe([(0.172, 0.65), (0.172, 0.664)], (0, 0, 0), "latao", 18, None, True)
    export(name)


table("cabaret_table", 0.56)
table("side_table", 0.38)


# Sofá de encosto em gomos. O baixo fica de costas para a câmera sem tapar quem senta.
def sofa(name, wide, back):
    box((wide, 0.6, 0.1), (0, 0.0, 0.05), "preto", 0)
    box((wide, 0.64, 0.16), (0, 0.0, 0.17), "couro", 0.02)
    seats = max(round(wide / 0.68), 1)
    for i in range(seats):
        x = (i + 0.5) * wide / seats - wide / 2
        soft((wide / seats - 0.012, 0.54, 0.15), (x, -0.06, 0.3), "couro", 0.05, None, 0.014)
    ribs = round(wide / 0.17)
    for i in range(ribs):
        x = (i + 0.5) * wide / ribs - wide / 2
        box((wide / ribs - 0.004, 0.14, back - 0.3), (x, 0.235, 0.3 + (back - 0.3) / 2), "couro", 0.045, None, 2)
    box((wide + 0.02, 0.07, back + 0.02), (0, 0.33, (back + 0.02) / 2), "madeira", 0.012)
    box((wide + 0.03, 0.1, 0.03), (0, 0.32, back + 0.025), "latao", 0.008)
    for side in (-1, 1):
        box((0.1, 0.7, 0.54), (side * (wide / 2 + 0.05), 0.0, 0.27), "madeira", 0.02)
        soft((0.13, 0.62, 0.09), (side * (wide / 2 + 0.05), -0.02, 0.56), "couro", 0.04)
    export(name)


sofa("sofa", 2.0, 0.96)
sofa("sofa_low", 2.1, 0.64)


# Balaustrada: corrimão de latão e balaústres de ferro
for x in (-0.8, 0.8):
    box((0.1, 0.1, 0.64), (x, 0, 0.32), "madeira", 0.014)
    box((0.13, 0.13, 0.03), (x, 0, 0.655), "latao", 0.008)
    ball(0.045, (x, 0, 0.705), "latao", 1)
box((1.52, 0.06, 0.05), (0, 0, 0.09), "madeira", 0.01)
rod([(-0.76, 0, 0.6), (0.76, 0, 0.6)], 0.03, "latao", 10)
for i in range(7):
    x = -0.6 + 0.2 * i
    lathe([(0.014, 0.11), (0.026, 0.18), (0.014, 0.25), (0.012, 0.36), (0.026, 0.45), (0.014, 0.52), (0.012, 0.58)],
          (x, 0, 0), "ferro", 8)
export("balustrade")


# Frente do palco com ribalta
def skirt(name, long, bulbs):
    box((long, 0.04, 0.36), (0, 0.02, 0.18), "preto", 0)
    count = round(long / 0.19)
    for i in range(count):
        x = (i + 0.5) * long / count - long / 2
        box((long / count - 0.012, 0.03, 0.31), (x, -0.012, 0.185), "madeira", 0.007)
    box((long + 0.06, 0.12, 0.05), (0, -0.01, 0.385), "latao", 0.012)
    for i in range(bulbs):
        x = (i + 0.5) * long / bulbs - long / 2
        lathe([(0.05, 0.0), (0.055, 0.012), (0.03, 0.022)], (x, 0.0, 0.41), "ferro", 10)
        ball(0.04, (x, 0.0, 0.452), "luz_quente", 1)
    export(name)


skirt("stage_front", 7.6, 12)
skirt("stage_side", 3.0, 0)


# Boca de cena: colunas, viga com lâmpadas e a sanefa de veludo
for side in (-1, 1):
    x = side * 4.0
    box((0.36, 0.34, 0.2), (x, 0, 0.1), "madeira", 0.02)
    box((0.28, 0.26, 2.7), (x, 0, 1.45), "madeira", 0.02)
    box((0.16, 0.02, 2.2), (x, -0.135, 1.45), "couro", 0.01)
    for z in (0.24, 2.66):
        box((0.34, 0.32, 0.05), (x, 0, z), "latao", 0.012)
    for i in range(8):
        ball(0.032, (x, -0.15, 0.48 + 0.28 * i), "luz_quente", 1)
box((8.4, 0.3, 0.36), (0, 0, 2.92), "madeira", 0.02)
box((8.44, 0.34, 0.03), (0, 0, 3.11), "madeira", 0.01)
for z in (2.75, 3.09):
    box((8.42, 0.03, 0.03), (0, -0.165, z), "latao", 0.008)
for i in range(24):
    ball(0.036, (-4.03 + 0.3504 * i, -0.17, 2.93), "luz_quente", 1)
for i in range(8):
    x = -3.36 + 0.96 * i
    curve = [(x - 0.5, 2.74)] + [(x - 0.5 * math.cos(math.pi * k / 10), 2.62 - 0.26 * math.sin(math.pi * k / 10))
                                for k in range(11)] + [(x + 0.5, 2.74)]
    plate(curve, 0.05 + 0.02 * (i % 2), (0, -0.05 - 0.02 * (i % 2), 0), "veludo")
export("proscenium")


# Sinuca
box((2.16, 1.22, 0.14), (0, 0, 0.5), "madeira", 0.03)
box((1.9, 0.96, 0.02), (0, 0, 0.572), "feltro", 0)
for side in (-1, 1):
    box((2.2, 0.13, 0.08), (0, side * 0.55, 0.6), "madeira", 0.02)
    box((0.13, 1.24, 0.08), (side * 1.035, 0, 0.6), "madeira", 0.02)
    for i in range(6):
        box((0.018, 0.018, 0.004), (-0.85 + 0.34 * i, side * 0.55, 0.641), "latao", 0)
    for y in (-0.42, 0.42):
        lathe([(0.05, 0.0), (0.075, 0.04), (0.05, 0.12), (0.085, 0.36), (0.085, 0.44)], (side * 0.86, y, 0), "madeira", 12)
for x in (-0.95, 0.0, 0.95):
    for y in (-0.48, 0.48):
        lathe([(0.066, 0.0), (0.066, 0.012)], (x, y, 0.632), "preto", 14)
        lathe([(0.066, 0.008), (0.082, 0.014)], (x, y, 0.63), "latao", 14, None, True)
spots = [(-0.55, 0.05, "tinta_branca"), (0.3, 0.0, "couro"), (0.37, 0.045, "garrafa_roxa"), (0.37, -0.045, "latao"),
         (0.44, 0.09, "couro"), (0.44, 0.0, "preto"), (0.44, -0.09, "garrafa_ambar"), (-0.1, -0.28, "latao"),
         (0.75, 0.31, "garrafa_verde")]
for x, y, mat in spots:
    ball(0.04, (x, y, 0.622), mat, 2)
rod([(-0.72, 0.62, 0.66), (0.5, 0.28, 0.655)], [0.017, 0.008], "madeira_clara", 8)
rod([(-0.72, 0.62, 0.66), (-0.36, 0.52, 0.659)], [0.018, 0.0145], "couro", 8)
export("pool_table")

# Alvo de dardos num armário aberto, com duas lousas
box((1.0, 0.06, 1.0), (0, -0.03, 0), "madeira", 0.015)
for side in (-1, 1):
    box((0.5, 0.05, 1.0), (side * 0.77, -0.05, 0), "madeira", 0.012)
    box((0.42, 0.02, 0.9), (side * 0.77, -0.072, 0), "preto", 0)
    for z in (-0.38, 0.38):
        rod([(side * 0.51, -0.07, z - 0.05), (side * 0.51, -0.07, z + 0.05)], 0.014, "latao", 8)
lathe([(0.44, 0), (0.44, 0.03)], (0, -0.06, 0), "preto", 40, [("X", 90)])
for i in range(20):
    a, b = math.tau * (i - 0.5) / 20, math.tau * (i + 0.5) / 20
    slices = ((0.05, 0.19, i % 2), (0.19, 0.215, 2 + i % 2), (0.215, 0.34, i % 2), (0.34, 0.365, 2 + i % 2))
    for low, high, tone in slices:
        ring = [(low * math.sin(a), low * math.cos(a)), (high * math.sin(a), high * math.cos(a)),
                (high * math.sin(b), high * math.cos(b)), (low * math.sin(b), low * math.cos(b))]
        plate(ring, 0.006, (0, -0.094, 0), ("papel", "ferro", "couro", "garrafa_verde")[tone])
lathe([(0.05, 0), (0.05, 0.008)], (0, -0.09, 0), "garrafa_verde", 16, [("X", 90)])
lathe([(0.024, 0), (0.024, 0.012)], (0, -0.09, 0), "couro", 12, [("X", 90)])
lathe([(0.366, 0), (0.37, 0.004), (0.374, 0)], (0, -0.092, 0), "aco_claro", 40, [("X", 90)], True)
export("dart_board")

# Dardo: a ponta fica na origem e o rabo sai para a frente
rod([(0, 0, 0), (0, -0.06, 0)], [0.002, 0.004], "aco_claro", 6)
rod([(0, -0.06, 0), (0, -0.09, 0), (0, -0.15, 0), (0, -0.17, 0)], [0.006, 0.014, 0.014, 0.006], "latao", 8)
for turn in (0, 90):
    plate([(-0.045, 0.0), (0.045, 0.0), (0.045, 0.002), (-0.045, 0.002)], 0.1, (0, -0.22, 0), "couro", 0, [("Y", turn)])
export("dart")


# Fliperama: a lateral recortada, letreiro, tela e painel
side_view = [(0.34, 0.0), (0.34, 1.5), (-0.22, 1.5), (-0.3, 1.42), (-0.27, 1.24), (-0.12, 1.18), (-0.02, 0.86),
             (-0.36, 0.76), (-0.36, 0.66), (-0.24, 0.6), (-0.24, 0.0)]
for x in (-0.36, 0.36):
    plate([(y, z) for y, z in side_view], 0.05, (x, 0, 0), "ferro", 0.006, [("Z", 90)])
    plate([(y * 1.004, z * 1.004) for y, z in side_view], 0.012, (x + math.copysign(0.022, x), 0, 0), "couro", 0,
          [("Z", 90)])
box((0.68, 0.5, 0.62), (0, 0.06, 0.31), "ferro", 0)
box((0.68, 0.3, 0.8), (0, 0.18, 1.05), "ferro", 0)
box((0.66, 0.06, 0.2), (0, -0.23, 1.38), "luz_vermelha", 0.01)
box((0.68, 0.1, 0.03), (0, -0.23, 1.25), "ferro", 0)
box((0.62, 0.02, 0.36), (0, -0.065, 1.02), "preto", 0, [("X", -17)])
box((0.52, 0.012, 0.3), (0, -0.08, 1.02), "luz_roxa", 0, [("X", -17)])
alien = ("..#..#..", "...##...", "..####..", ".##..##.", "########", "#.####.#", "#.#..#.#", "...##...")
for j, line in enumerate(alien):
    for i, dot in enumerate(line):
        if dot == "#":
            z = 0.115 - 0.028 * j
            box((0.026, 0.006, 0.026), (-0.098 + 0.028 * i, -0.09 - 0.0, 1.02 + 0.0), "luz_quente", 0,
                [("X", -17), ("Z", 0)])
            parts[-1].data.transform(Matrix.Translation((0, z * math.sin(math.radians(17)), z * math.cos(math.radians(17)))))
box((0.68, 0.32, 0.03), (0, -0.2, 0.8), "aco", 0.008, [("X", 16)])
lathe([(0.02, 0.0), (0.008, 0.01), (0.008, 0.08)], (-0.17, -0.21, 0.81), "aco_claro", 8)
ball(0.028, (-0.17, -0.21, 0.905), "couro", 1)
for i, mat in enumerate(("couro", "latao", "garrafa_roxa")):
    lathe([(0.028, 0), (0.024, 0.02)], (0.06 + 0.09 * i, -0.21, 0.808), mat, 10)
box((0.3, 0.02, 0.3), (0, -0.195, 0.33), "aco", 0.008)
for x in (-0.06, 0.06):
    box((0.05, 0.012, 0.08), (x, -0.21, 0.38), "luz_vermelha", 0)
export("arcade")


# Barril
lathe([(0.24, 0.0), (0.27, 0.06), (0.31, 0.28), (0.318, 0.39), (0.31, 0.5), (0.27, 0.72), (0.24, 0.78)], (0, 0, 0),
      "madeira_clara", 20)
for z, r in ((0.07, 0.276), (0.24, 0.307), (0.54, 0.307), (0.71, 0.276)):
    lathe([(r, z - 0.022), (r + 0.004, z), (r, z + 0.022)], (0, 0, 0), "ferro", 20, None, True)
lathe([(0.212, 0.782), (0.21, 0.784)], (0, 0, 0), "madeira", 20)
export("barrel")


# Moldura 0,8 x 0,62; a foto entra na cena
for z in (-0.285, 0.285):
    box((0.8, 0.045, 0.05), (0, -0.02, z), "madeira", 0.012)
for x in (-0.375, 0.375):
    box((0.05, 0.045, 0.62), (x, -0.02, 0), "madeira", 0.012)
box((0.72, 0.01, 0.54), (0, -0.01, 0), "papel", 0)
export("photo_frame")


# Memorial: ganchos para as plaquinhas de quem não voltou, com velas embaixo
box((1.7, 0.06, 0.86), (0, -0.03, 0.05), "madeira", 0.018)
box((1.56, 0.02, 0.72), (0, -0.062, 0.05), "la", 0)
box((1.74, 0.09, 0.05), (0, -0.045, 0.5), "latao", 0.012)
box((1.74, 0.24, 0.05), (0, -0.12, -0.42), "madeira", 0.012)
for j in range(2):
    for i in range(8):
        rod([(-0.66 + 0.1886 * i, -0.07, 0.34 - 0.36 * j), (-0.66 + 0.1886 * i, -0.115, 0.35 - 0.36 * j)], 0.008, "latao", 6)
for x, h in ((-0.7, 0.1), (-0.58, 0.07), (0.56, 0.12), (0.7, 0.08)):
    lathe([(0.03, 0.0), (0.03, h)], (x, -0.13, -0.395), "tinta_branca", 10)
    lathe([(0.0, 0.0), (0.014, 0.02), (0.0, 0.06)], (x, -0.13, -0.39 + h), "luz_quente", 6, None, True)
export("memorial")

# Plaquinhas de identificação, com a corrente
for dx, turn in ((-0.012, 5), (0.014, -7)):
    outline = [(0.045 * math.cos(math.tau * k / 14) , 0.03 * (1 if math.sin(math.tau * k / 14) > 0 else -1)
                + 0.05 * math.sin(math.tau * k / 14)) for k in range(14)]
    plate(outline, 0.008, (dx, -0.012 - abs(dx), -0.19), "aco_claro", 0, [("Y", turn)])
bend([(0, -0.01, -0.12), (-0.03, -0.006, -0.05), (0, 0, 0.0), (0.03, -0.006, -0.05), (0, -0.01, -0.12)], 0.005,
     "aco_claro", 0.02, 5, 3)
export("dog_tag")


# Letreiro de neon da casa
def tube(points):
    rod(points, 0.026, "luz_vermelha", 8)


def arc(cx, cz, rx, rz, a, b, steps=14):
    return [(cx + rx * math.cos(math.radians(a + (b - a) * i / steps)), -0.07,
             cz + rz * math.sin(math.radians(a + (b - a) * i / steps))) for i in range(steps + 1)]


tube(arc(-0.5, 0.0, 0.2, 0.24, 48, 318) + [(-0.3, -0.07, -0.16), (-0.3, -0.07, -0.02), (-0.45, -0.07, -0.02)])
tube([(-0.2, -0.07, -0.24), (0.0, -0.07, 0.24), (0.2, -0.07, -0.24)])
tube([(-0.12, -0.07, -0.07), (0.12, -0.07, -0.07)])
tube(arc(0.49, 0.12, 0.155, 0.12, 30, 270, 12) + arc(0.49, -0.12, 0.165, 0.12, 90, -150, 12)[1:])
for x in (-0.24, 0.25):
    ball(0.034, (x, -0.07, -0.21), "luz_vermelha", 1)
for x in (-0.5, 0.0, 0.49):
    for z in (0.2, -0.2):
        rod([(x, 0, z), (x, -0.06, z)], 0.008, "ferro", 5)
export("neon")


# Lambri: um metro de tábuas com rodapé e arremate de latão
for i in range(5):
    box((0.192, 0.03, 0.86), (-0.4 + 0.2 * i, -0.015, 0.53), "lambri", 0.008)
box((1.0, 0.055, 0.12), (0, -0.0275, 0.06), "lambri", 0.01)
box((1.0, 0.075, 0.05), (0, -0.0375, 0.975), "lambri", 0.012)
box((1.0, 0.03, 0.022), (0, -0.055, 0.94), "latao", 0.005)
export("wainscot")


# Caixa de viagem dos instrumentos
box((0.95, 0.52, 0.5), (0, 0, 0.36), "preto", 0.01)
for x in (-0.465, 0.465):
    for y in (-0.25, 0.25):
        box((0.03, 0.03, 0.52), (x, y, 0.36), "aco_claro", 0.004)
for z in (0.12, 0.42, 0.605):
    for y in (-0.26, 0.26):
        box((0.95, 0.014, 0.026), (0, y, z), "aco_claro", 0)
    for x in (-0.475, 0.475):
        box((0.014, 0.52, 0.026), (x, 0, z), "aco_claro", 0)
for x in (-0.2, 0.2):
    box((0.09, 0.02, 0.1), (x, -0.262, 0.41), "aco_claro", 0.008)
for x in (-0.38, 0.38):
    for y in (-0.18, 0.18):
        ball(0.055, (x, y, 0.055), "borracha", 1)
export("road_case")

# Amplificador
box((0.7, 0.36, 0.62), (0, 0, 0.33), "couro_preto", 0.02)
box((0.6, 0.02, 0.4), (0, -0.182, 0.26), "la", 0.006)
box((0.62, 0.02, 0.1), (0, -0.182, 0.55), "latao", 0.006)
for i in range(6):
    lathe([(0.018, 0), (0.014, 0.022)], (-0.22 + 0.075 * i, -0.19, 0.55), "ferro", 8, [("X", 90)])
ball(0.012, (0.25, -0.195, 0.55), "luz_vermelha", 1)
rod([(-0.12, 0, 0.64), (-0.12, 0, 0.68), (0.12, 0, 0.68), (0.12, 0, 0.64)], 0.014, "couro_preto", 6)
export("amp")


# Coisas de cima do balcão: torneira de chope, registradora, abajur de banqueiro
lathe([(0.1, 0.0), (0.1, 0.02), (0.045, 0.04), (0.045, 0.3), (0.06, 0.33)], (0, 0, 0), "latao", 16)
box((0.5, 0.09, 0.09), (0, 0, 0.36), "latao", 0.03, None, 2)
for x, mat in ((-0.17, "couro"), (0.0, "ferro"), (0.17, "garrafa_roxa")):
    rod([(x, -0.03, 0.35), (x, -0.11, 0.34), (x, -0.12, 0.27)], 0.012, "aco_claro", 8)
    lathe([(0.012, 0.0), (0.022, 0.05), (0.018, 0.14)], (x, -0.06, 0.4), mat, 8)
box((0.5, 0.2, 0.02), (0, -0.1, 0.01), "aco", 0.004)
export("beer_tap")
box((0.46, 0.4, 0.16), (0, 0, 0.08), "madeira", 0.012)
box((0.42, 0.3, 0.14), (0, 0.04, 0.2), "latao", 0.03, [("X", 14)], 2)
for j in range(3):
    for i in range(6):
        lathe([(0.015, 0), (0.015, 0.014)], (-0.14 + 0.056 * i, -0.1 + 0.055 * j, 0.24 + 0.014 * j), "tinta_branca", 8)
box((0.36, 0.1, 0.14), (0, 0.13, 0.34), "latao", 0.02, None, 2)
box((0.28, 0.01, 0.07), (0, 0.078, 0.35), "luz_abajur", 0)
rod([(0.23, 0.0, 0.14), (0.3, 0.0, 0.14), (0.3, -0.06, 0.24)], 0.012, "aco_claro", 6)
export("register")
lathe([(0.09, 0.0), (0.09, 0.016), (0.02, 0.03), (0.012, 0.05), (0.012, 0.3)], (0, 0, 0), "latao", 14)
box((0.34, 0.14, 0.05), (0, -0.03, 0.32), "garrafa_verde", 0.02, None, 2)
box((0.3, 0.1, 0.012), (0, -0.03, 0.292), "luz_quente", 0)
export("banker_lamp")


# Copos
lathe([(0.036, 0.0), (0.042, 0.01), (0.046, 0.1)], (0, 0, 0), "garrafa_clara", 12, None, True)
lathe([(0.036, 0.004), (0.041, 0.06), (0.0, 0.061)], (0, 0, 0), "garrafa_ambar", 12)
export("tumbler")
lathe([(0.045, 0.0), (0.04, 0.008), (0.007, 0.014), (0.007, 0.1), (0.03, 0.115), (0.075, 0.185)], (0, 0, 0),
      "garrafa_clara", 14)
lathe([(0.0, 0.18), (0.068, 0.181)], (0, 0, 0), "couro", 14, None, True)
export("cocktail")


# Mesa do ausente: toalha branca, copo virado, vela, rosa e um lugar que ninguém ocupa
lathe([(0.36, 0.1), (0.35, 0.3), (0.375, 0.5), (0.4, 0.528), (0.39, 0.54)], (0, 0, 0), "lencol", 24)
lathe([(0.2, 0.0), (0.2, 0.02), (0.05, 0.06), (0.04, 0.3)], (0, 0, 0), "ferro", 14)
lathe([(0.12, 0.541), (0.125, 0.55)], (0, -0.12, 0), "louca", 18)
lathe([(0.044, 0.541), (0.034, 0.63), (0.0, 0.632)], (0.21, -0.02, 0), "garrafa_clara", 12, None, True)
lathe([(0.05, 0.541), (0.05, 0.55), (0.016, 0.56), (0.016, 0.6)], (-0.2, 0.02, 0), "latao", 12)
lathe([(0.018, 0.6), (0.018, 0.72)], (-0.2, 0.02, 0), "tinta_branca", 10)
lathe([(0.0, 0.725), (0.016, 0.745), (0.0, 0.8)], (-0.2, 0.02, 0), "luz_quente", 8, None, True)
lathe([(0.03, 0.541), (0.036, 0.58), (0.014, 0.62), (0.018, 0.65)], (0.04, 0.16, 0), "garrafa_clara", 12)
rod([(0.04, 0.16, 0.6), (0.05, 0.15, 0.74), (0.08, 0.13, 0.8)], 0.006, "garrafa_verde", 5)
ball(0.036, (0.084, 0.126, 0.82), "couro", 1)
export("reserved_table")


# Cortina do fundo do palco: pano pesado, com as dobras mais abertas embaixo
def drape(name, wide, tall, folds):
    mesh = bmesh.new()
    nx, nz = folds * 8, 5
    grid = []
    for j in range(nz + 1):
        z = tall * j / nz
        deep = 0.12 - 0.05 * j / nz
        grid.append([])
        for i in range(nx + 1):
            t = i / nx
            fold = math.sin(math.tau * folds * t + 0.9 * math.sin(math.tau * 3 * t))
            grid[-1].append(mesh.verts.new((wide * (t - 0.5), -0.13 - deep * fold, z)))
    for j in range(nz):
        for i in range(nx):
            mesh.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    add(mesh, "veludo", True, 180)
    export(name)


drape("stage_curtain", 7.9, 2.5, 26)


# Banco redondo do clube, na mesma altura do que os figurantes usam
lathe([(0.17, 0.0), (0.17, 0.016), (0.05, 0.04), (0.026, 0.07), (0.026, 0.27), (0.12, 0.29)], (0, 0, 0), "ferro", 16)
lathe([(0.205, 0.285), (0.215, 0.29), (0.215, 0.315), (0.205, 0.32)], (0, 0, 0), "latao", 20)
lathe([(0.2, 0.318), (0.222, 0.335), (0.215, 0.36), (0.16, 0.378)], (0, 0, 0), "couro", 20)
export("club_stool")


# Moldura de cartaz 0,66 x 0,97; o cartaz entra na cena
for z in (-0.47, 0.47):
    box((0.66, 0.035, 0.035), (0, -0.016, z), "latao", 0.008)
for x in (-0.315, 0.315):
    box((0.035, 0.035, 0.97), (x, -0.016, 0), "latao", 0.008)
box((0.62, 0.01, 0.93), (0, -0.006, 0), "preto", 0)
export("poster_frame")


# Tampo que fecha a ponta do balcão
box((0.05, 1.42, 0.8), (0, 0, 0.42), "madeira", 0.01)
box((0.14, 1.46, 0.06), (0, 0, 0.843), "pedra", 0.012, None, 2)
export("bar_flap")
