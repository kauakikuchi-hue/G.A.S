"""Móveis e peças das salas da base. Um .glb por peça em levels/base/props/.

    blender -b --factory-startup --python art_source/base/moveis_base.py
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403

random.seed(5)

# ---------- Estrutura ----------

# Pilar de aço em I, da altura da parede do fundo
for side in (-1, 1):
    box((0.26, 0.035, 2.4), (0, side * 0.11, 1.2), "aco_parede", 0.006)
box((0.035, 0.2, 2.4), (0, 0, 1.2), "aco_parede", 0)
box((0.36, 0.34, 0.05), (0, 0, 0.025), "aco_parede", 0.008)
box((0.32, 0.3, 0.06), (0, 0, 2.37), "aco_parede", 0.008)
bolts([(x, -0.128, z) for x in (-0.08, 0.08) for z in (0.3, 0.42, 2.0, 2.12)])
export("pillar")

# Batente da porta: vão de 2,6 m
for side in (-1, 1):
    box((0.3, 0.62, 2.3), (side * 1.45, 0, 1.15), "aco_parede", 0.02)
    box((0.1, 0.66, 2.1), (side * 1.36, 0, 1.05), "ferro_parede", 0.01)
    box((0.36, 0.7, 0.16), (side * 1.45, 0, 0.08), "aco_parede", 0.015)
    bolts([(side * 1.5, -0.315, z) for z in (0.4, 0.9, 1.4, 1.9)], "ferro_parede")
box((3.2, 0.64, 0.3), (0, 0, 2.3), "aco_parede", 0.02)
box((2.6, 0.5, 0.05), (0, 0, 2.13), "ferro_parede", 0)
box((1.5, 0.05, 0.1), (0, -0.335, 2.3), "ferro_parede", 0.008)
box((1.36, 0.03, 0.055), (0, -0.362, 2.3), "luz_quente", 0)
export("door_frame")

# Folha da porta: corre para dentro da parede
box((1.3, 0.1, 2.08), (0, 0, 1.04), "aco_parede", 0.012)
for z, h in ((0.36, 0.5), (1.02, 0.5), (1.74, 0.42)):
    box((1.08, 0.05, h), (0, -0.05, z), "aco_claro_parede", 0.03)
box((0.09, 0.14, 2.06), (-0.6, 0, 1.03), "ferro_parede", 0.01)
box((0.07, 0.04, 0.5), (0.4, -0.09, 1.05), "ferro_parede", 0.015)
for i in range(4):
    plate([(-0.5 + 0.28 * i, 0.03), (-0.36 + 0.28 * i, 0.03), (-0.24 + 0.28 * i, 0.12), (-0.38 + 0.28 * i, 0.12)],
          0.006, (0, -0.055, 0.0), "tinta_branca")
export("door_leaf")

# Canos: reto de 1 m, registro e braçadeira
lathe([(0.075, -0.5), (0.075, 0.5)], (0, 0, 0), "cano", 12, [("Y", 90)], True)
export("pipe")
lathe([(0.1, -0.16), (0.1, -0.12), (0.085, -0.1), (0.1, 0.0), (0.085, 0.1), (0.1, 0.12), (0.1, 0.16)], (0, 0, 0),
      "aco_parede", 12, [("Y", 90)])
rod([(0, 0, 0.05), (0, -0.16, 0.05)], 0.02, "ferro")
ring = [(0.1 * math.cos(math.tau * i / 14), -0.17, 0.05 + 0.1 * math.sin(math.tau * i / 14)) for i in range(15)]
rod(ring, 0.014, "tinta_branca", 6)
for a in (0, 1, 2):
    c, s = math.cos(a * math.pi / 3), math.sin(a * math.pi / 3)
    rod([(-0.1 * c, -0.17, 0.05 - 0.1 * s), (0.1 * c, -0.17, 0.05 + 0.1 * s)], 0.009, "tinta_branca", 5)
export("pipe_valve")
box((0.05, 0.2, 0.03), (0, 0.04, -0.1), "aco_parede", 0)
box((0.05, 0.03, 0.26), (0, 0.13, 0), "aco_parede", 0)
lathe([(0.086, -0.025), (0.086, 0.025)], (0, 0, 0), "aco_parede", 12, [("Y", 90)])
export("pipe_clamp")

# Luminária de tubo e arandela de grade
box((1.24, 0.14, 0.12), (0, 0.02, 0.05), "ferro", 0.015)
box((1.1, 0.08, 0.075), (0, -0.06, -0.02), "luz_quente", 0.02)
for x in (-0.58, 0.58):
    box((0.07, 0.16, 0.11), (x, 0, 0.02), "aco_parede", 0.01)
export("tube_lamp")
box((1.24, 0.14, 0.12), (0, 0.02, 0.05), "ferro", 0.015)
box((1.1, 0.08, 0.075), (0, -0.06, -0.02), "luz_fria", 0.02)
for x in (-0.58, 0.58):
    box((0.07, 0.16, 0.11), (x, 0, 0.02), "aco_parede", 0.01)
export("tube_lamp_cold")
lathe([(0.13, 0), (0.13, 0.04), (0.1, 0.06)], (0, 0.03, 0), "aco_parede", 14, [("X", 90)])
lathe([(0.085, 0), (0.085, 0.09), (0.05, 0.13)], (0, -0.02, 0), "luz_quente", 12, [("X", 90)])
for a in range(4):
    c, s = math.cos(a * math.pi / 4), math.sin(a * math.pi / 4)
    rod([(0.105 * c, 0, 0.105 * s), (0.1 * c, -0.12, 0.1 * s), (0, -0.17, 0), (-0.1 * c, -0.12, -0.1 * s),
         (-0.105 * c, 0, -0.105 * s)], 0.008, "ferro", 5)
export("cage_lamp")

# Duto de ar de 2 m com grelha
box((2.0, 0.42, 0.36), (0, 0, 0), "aco_parede", 0.012)
for x in (-0.98, 0, 0.98):
    box((0.05, 0.46, 0.4), (x, 0, 0), "aco_parede", 0.006)
box((0.62, 0.02, 0.22), (0.48, -0.215, 0), "ferro", 0)
for i in range(5):
    box((0.6, 0.03, 0.016), (0.48, -0.222, -0.085 + 0.042 * i), "aco_claro", 0, [("X", 35)])
export("duct")

# ---------- Salão ----------

# Pedestal de oito lados
lathe([(0.66, 0.0), (0.68, 0.03), (0.68, 0.09), (0.6, 0.13)], (0, 0, 0), "ferro", 8, [("Z", 22.5)])
lathe([(0.56, 0.12), (0.54, 0.46)], (0, 0, 0), "concreto", 8, [("Z", 22.5)])
lathe([(0.6, 0.45), (0.62, 0.47), (0.62, 0.53), (0.58, 0.56)], (0, 0, 0), "aco_claro", 8, [("Z", 22.5)])
export("pedestal")
# Pedestal grande, de dois degraus
lathe([(1.5, 0.0), (1.52, 0.03), (1.52, 0.2), (1.46, 0.24)], (0, 0, 0), "concreto", 8, [("Z", 22.5)])
lathe([(1.12, 0.23), (1.14, 0.26), (1.14, 0.32), (1.06, 0.36)], (0, 0, 0), "ferro", 8, [("Z", 22.5)])
lathe([(1.0, 0.35), (0.96, 0.8)], (0, 0, 0), "concreto", 8, [("Z", 22.5)])
lathe([(1.02, 0.79), (1.05, 0.82), (1.05, 0.9), (0.98, 0.94)], (0, 0, 0), "latao", 8, [("Z", 22.5)])
export("pedestal_big")

# Placa em pé, virada para quem olha de cima: 1,6 m de largura
box((1.6, 0.045, 0.66), (0, 0, 0.39), "ferro", 0.012, [("X", -35)])
box((1.52, 0.02, 0.58), (0, -0.0245, 0.39 + 0.0172), "preto", 0.0, [("X", -35)])
for x in (-0.6, 0.6):
    box((0.07, 0.07, 0.3), (x, 0.06, 0.15), "ferro", 0.008)
    box((0.2, 0.26, 0.03), (x, 0.06, 0.015), "ferro", 0.006)
export("plaque")

# Nicho: painel com ripas de aço, moldura e capa de luz em cima
box((1.76, 0.06, 2.06), (0, 0.02, 1.03), "ferro", 0)
for i in range(11):
    box((0.09, 0.05, 1.86), (-0.75 + 0.15 * i, -0.03, 0.99), "aco_claro", 0.012)
for x in (-0.9, 0.9):
    box((0.1, 0.18, 2.1), (x, -0.02, 1.05), "aco_parede", 0.012)
box((1.92, 0.34, 0.14), (0, -0.1, 2.12), "aco_parede", 0.015)
box((1.6, 0.1, 0.04), (0, -0.2, 2.04), "luz_quente", 0)
export("niche")

# ---------- Dormitório ----------


def bed(name, messy):
    for y in (-0.98, 0.98):
        h = 0.78 if y > 0 else 0.58
        bend([(-0.5, y, 0), (-0.5, y, h), (0.5, y, h), (0.5, y, 0)], 0.032, "ferro", 0.12)
        for x in (-0.25, 0, 0.25):
            rod([(x, y, 0.3), (x, y, h - 0.02)], 0.016, "ferro", 6)
        rod([(-0.5, y, 0.3), (0.5, y, 0.3)], 0.022, "ferro", 6)
    for x in (-0.48, 0.48):
        box((0.05, 1.94, 0.08), (x, 0, 0.31), "ferro", 0.008)
    soft((0.96, 1.9, 0.2), (0, 0, 0.42), "lencol", 0.07)
    soft((0.68, 0.4, 0.16), (0.02 if messy else 0, 0.7, 0.57), "lencol", 0.075, [("Z", 9 if messy else 0)], 0.03)
    if messy:
        def fold(x, y):
            z = 0.145 + 0.045 * math.sin(x * 9 + y * 5) * math.cos(y * 7 - x * 3) + 0.04 * math.sin(y * 13 + 2 * x)
            over = max(0.0, abs(x) - 0.47)
            return z - over * 2.6
        sheet((1.14, 1.1), (0.05, -0.28, 0.48), "la", fold, (22, 22))
    else:
        def tight(x, y):
            over = max(0.0, abs(x) - 0.47)
            return 0.055 + 0.01 * math.sin(x * 11) * math.sin(y * 6) - over * 3.6
        sheet((1.1, 1.3), (0, -0.3, 0.485), "la", tight, (22, 14))
        box((0.98, 0.2, 0.035), (0, 0.36, 0.555), "lencol", 0.014)
    export(name)


bed("bed", False)
bed("bed_messy", True)

# Armário de duas portas, com o número pintado depois, no jogo
box((0.98, 0.56, 0.08), (0, 0, 0.04), "ferro", 0.006)
box((0.98, 0.56, 1.8), (0, 0, 0.98), "chapa", 0.02)
for side in (-1, 1):
    box((0.45, 0.03, 1.68), (side * 0.235, -0.285, 0.98), "chapa", 0.012)
    for z in (1.62, 1.68, 1.74):
        box((0.26, 0.014, 0.018), (side * 0.235, -0.303, z), "preto", 0)
    for z in (0.24, 0.3):
        box((0.26, 0.014, 0.018), (side * 0.235, -0.303, z), "preto", 0)
box((0.03, 0.045, 0.2), (0.045, -0.315, 0.95), "latao", 0.008)
box((0.07, 0.03, 0.09), (0.045, -0.305, 0.95), "ferro", 0.006)
box((1.02, 0.6, 0.05), (0, 0, 1.9), "ferro", 0.01)
export("wardrobe")

# Baú do pé da cama
box((0.84, 0.44, 0.32), (0, 0, 0.18), "chapa", 0.015)
box((0.88, 0.48, 0.1), (0, 0, 0.39), "chapa", 0.02)
for x in (-0.3, 0.3):
    box((0.06, 0.5, 0.42), (x, 0, 0.225), "ferro", 0.006)
box((0.1, 0.03, 0.1), (0, -0.25, 0.34), "latao", 0.008)
export("trunk")

# Mesa de rancho com dois bancos
box((1.9, 0.72, 0.06), (0, 0, 0.6), "madeira_clara", 0.012)
for x in (-0.7, 0.7):
    bend([(x, -0.28, 0), (x, -0.2, 0.56), (x, 0.2, 0.56), (x, 0.28, 0)], 0.028, "ferro", 0.06)
rod([(-0.7, 0, 0.3), (0.7, 0, 0.3)], 0.02, "ferro", 6)
export("mess_table")
box((1.8, 0.3, 0.05), (0, 0, 0.345), "madeira_clara", 0.012)
for x in (-0.68, 0.68):
    bend([(x, -0.12, 0), (x, -0.1, 0.32), (x, 0.1, 0.32), (x, 0.12, 0)], 0.022, "ferro", 0.05)
export("bench")

# Prateleira de aço de três andares
for x in (-0.76, 0.76):
    for y in (-0.2, 0.2):
        box((0.05, 0.05, 1.8), (x, y, 0.9), "aco", 0.004)
for z in (0.16, 0.76, 1.36):
    box((1.58, 0.46, 0.04), (0, 0, z), "aco_claro", 0.006)
box((1.56, 0.02, 0.06), (0, 0.2, 1.76), "aco", 0)
export("shelf")

# Caixa de munição e caixa comprida
box((0.62, 0.4, 0.34), (0, 0, 0.18), "chapa", 0.012)
box((0.66, 0.44, 0.07), (0, 0, 0.375), "chapa", 0.012)
for x in (-0.33, 0.33):
    box((0.03, 0.22, 0.04), (x, 0, 0.24), "ferro", 0.006)
for x in (-0.2, 0.2):
    box((0.05, 0.03, 0.12), (x, -0.215, 0.34), "aco_claro", 0.006)
export("ammo_box")
for z in (0.09, 0.23, 0.37):
    for y in (-0.25, 0.25):
        box((1.2, 0.035, 0.125), (0, y, z), "madeira_clara", 0.006)
    for x in (-0.6, 0.6):
        box((0.035, 0.5, 0.125), (x, 0, z), "madeira_clara", 0.006)
box((1.24, 0.56, 0.04), (0, 0, 0.455), "madeira_clara", 0.008)
for x in (-0.42, 0.42):
    box((0.09, 0.6, 0.47), (x, 0, 0.25), "madeira_clara", 0.008)
export("crate")

# Capacete velho e máscara de treino pendurada
lathe([(0.2, 0.0), (0.205, 0.01), (0.175, 0.03), (0.165, 0.08), (0.13, 0.135), (0.07, 0.165), (0.0, 0.172)], (0, 0, 0),
      "chapa", 18)
rod([(0.17, 0, 0.02), (0.1, -0.06, -0.09), (-0.1, -0.06, -0.09), (-0.17, 0, 0.02)], 0.01, "couro_preto", 5)
export("helmet")

# Halteres num cavalete e banco de supino
box((1.3, 0.44, 0.05), (0, 0, 0.03), "ferro", 0.01)
for x in (-0.6, 0.6):
    box((0.06, 0.4, 0.62), (x, 0, 0.34), "aco", 0.01)
for y, z in ((-0.12, 0.3), (0.08, 0.6)):
    box((1.2, 0.2, 0.04), (0, y, z), "aco", 0.006, [("X", -14)])
    for i in range(4):
        r = 0.095 - 0.012 * i if z < 0.5 else 0.075 - 0.008 * i
        x = -0.44 + 0.295 * i
        rod([(x, y - 0.13, z + 0.1), (x, y + 0.13, z + 0.1)], 0.018, "aco_claro", 6)
        for s in (-1, 1):
            lathe([(r, -0.03), (r, 0.03)], (x, y + s * 0.1, z + 0.1), "ferro", 6, [("X", 90)])
export("dumbbells")

# Saco de pancada: cavalete fixo e saco à parte, para balançar
bend([(-0.1, 0.62, 0), (-0.1, 0.62, 2.0), (-0.1, -0.1, 2.0)], 0.05, "aco", 0.1)
box((1.0, 0.16, 0.08), (0, 0.62, 0.04), "aco", 0.012)
box((0.16, 1.3, 0.08), (-0.1, 0.1, 0.04), "aco", 0.012)
bend([(-0.1, 0.6, 1.5), (-0.1, 0.18, 1.96)], 0.03, "aco", 0.02)
export("bag_stand")
lathe([(0.02, -1.3), (0.2, -1.28), (0.235, -1.2), (0.225, -0.75), (0.235, -0.36), (0.2, -0.28), (0.06, -0.26)],
      (0, 0, 0), "couro_preto", 18)
for z in (-1.05, -0.5):
    lathe([(0.238, z - 0.05), (0.243, z), (0.238, z + 0.05)], (0, 0, 0), "tinta_branca", 18, None, True)
for a in range(3):
    c, s = math.cos(a * 2.094), math.sin(a * 2.094)
    rod([(0.15 * c, 0.15 * s, -0.27), (0, 0, 0)], 0.009, "ferro", 5)
export("bag")

# Alvo de tiro: vulto de mutante em chapa, com a dobradiça no pé
body = [(-0.2, 0.0), (-0.26, 0.35), (-0.45, 0.42), (-0.56, 0.75), (-0.5, 1.05), (-0.3, 1.16), (-0.2, 1.24),
        (-0.22, 1.45), (-0.12, 1.58), (0.12, 1.58), (0.22, 1.45), (0.2, 1.24), (0.3, 1.16), (0.5, 1.05),
        (0.56, 0.75), (0.45, 0.42), (0.26, 0.35), (0.2, 0.0)]
plate(body, 0.05, (0, 0, 0), "tinta_branca", 0.008)
plate([(x * 0.93, 0.02 + z * 0.965) for x, z in body], 0.056, (0, 0, 0), "preto", 0)
for r, mat in ((0.24, "tinta_branca"), (0.17, "preto"), (0.1, "tinta_branca")):
    k = {0.24: 0.0, 0.17: 0.002, 0.1: 0.004}[r]
    lathe([(r, 0), (r, 0.031 + k)], (0, 0, 0.82), mat, 20, [("X", 90)])
export("target")
box((1.1, 0.3, 0.1), (0, 0, 0.05), "aco", 0.015)
for x in (-0.3, 0.3):
    box((0.07, 0.12, 0.16), (x, 0, 0.14), "ferro", 0.01)
export("target_base")

# Balcão do estande: módulo de 1,8 m com divisória
box((1.8, 0.5, 0.07), (0, 0, 0.8), "madeira", 0.012)
box((1.8, 0.06, 0.74), (0, 0.16, 0.4), "aco", 0.012)
box((1.7, 0.03, 0.2), (0, -0.2, 0.68), "aco_claro", 0.01)
for x in (-0.87, 0.87):
    box((0.06, 0.46, 0.78), (x, 0, 0.39), "ferro", 0.01)
export("range_counter")
# Protetor de ouvido e pente vazio, para o balcão
bend([(-0.09, 0, 0.02), (-0.09, 0, 0.16), (0.09, 0, 0.16), (0.09, 0, 0.02)], 0.012, "ferro", 0.08, 6)
for x in (-0.09, 0.09):
    lathe([(0.05, -0.025), (0.05, 0.025)], (x, 0, 0.05), "tinta_branca", 12, [("Y", 90)])
export("ear_muffs")

# Sacos de areia: pilha de 1,5 m
for row, (n, z) in enumerate(((4, 0.1), (3, 0.27), (4, 0.44))):
    for i in range(n):
        x = (i - (n - 1) / 2) * 0.4 + 0.02 * random.uniform(-1, 1)
        soft((0.44, 0.34, 0.2), (x, 0.02 * random.uniform(-1, 1), z), "la", 0.085, [("Z", random.uniform(-7, 7))], 0.01)
export("sandbags")

# ---------- Banheiro ----------

# Vaso com caixa acoplada
lathe([(0.14, 0.0), (0.15, 0.04), (0.12, 0.12), (0.16, 0.24), (0.215, 0.34), (0.22, 0.38), (0.17, 0.385), (0.13, 0.3),
       (0.05, 0.24)], (0, -0.1, 0), "louca", 20)
box((0.3, 0.24, 0.34), (0, 0.16, 0.2), "louca", 0.04, None, 2)
box((0.46, 0.2, 0.36), (0, 0.24, 0.56), "louca", 0.035, None, 2)
box((0.5, 0.24, 0.05), (0, 0.24, 0.76), "louca", 0.02, None, 2)
lathe([(0.03, 0), (0.03, 0.02)], (0, 0.24, 0.785), "aco_claro", 12)
lathe([(0.225, 0.0), (0.23, 0.015), (0.22, 0.03), (0.15, 0.03), (0.145, 0.0)], (0, -0.1, 0.385), "preto", 20)
lathe([(0.13, 0), (0.0, 0.002)], (0, -0.1, 0.31), "agua", 16)
export("toilet")

# Divisória e porta das cabines: baixas, na altura de um agente. O capacete de quem senta aparece.
box((0.05, 1.45, 0.84), (0, 0, 0.56), "chapa", 0.008)
for y in (-0.66, 0.6):
    box((0.06, 0.06, 0.16), (0, y, 0.08), "ferro", 0.006)
box((0.08, 0.08, 1.04), (0, -0.74, 0.52), "ferro", 0.01)
export("stall_wall")
box((0.88, 0.045, 0.76), (0.44, 0, 0.56), "chapa", 0.01)
box((0.12, 0.03, 0.04), (0.78, -0.035, 0.6), "aco_claro", 0.006)
lathe([(0.045, 0), (0.045, 0.02)], (0.78, -0.02, 0.76), "aco_claro", 12, [("X", 90)])
for z in (0.3, 0.82):
    box((0.05, 0.07, 0.1), (0.02, 0, z), "ferro", 0.006)
export("stall_door")

# Pia de parede com torneira
box((0.62, 0.44, 0.16), (0, 0, 0.72), "louca", 0.05, None, 2, 1.06)
lathe([(0.17, 0.0), (0.2, 0.012)], (0, -0.03, 0.795), "agua", 18)
lathe([(0.205, 0.0), (0.21, 0.014), (0.195, 0.014)], (0, -0.03, 0.795), "louca", 18)
box((0.66, 0.1, 0.12), (0, 0.2, 0.84), "louca", 0.03, None, 2)
bend([(0, 0.18, 0.88), (0, 0.18, 1.04), (0, -0.02, 1.04), (0, -0.02, 0.98)], 0.018, "aco_claro", 0.05)
for x in (-0.14, 0.14):
    lathe([(0.03, 0), (0.022, 0.04), (0.034, 0.06), (0.03, 0.075)], (x, 0.18, 0.9), "aco_claro", 8)
bend([(0, 0.05, 0.66), (0, 0.05, 0.42), (0, 0.24, 0.42)], 0.03, "aco_claro", 0.06)
export("sink")
box((0.74, 0.04, 0.86), (0, 0, 0), "aco_claro", 0.012)
box((0.66, 0.02, 0.78), (0, -0.018, 0), "espelho", 0.0)
export("mirror")

# Chuveiro: cano, crivo e registro
bend([(0, 0.0, 0.7), (0, 0.0, 1.95), (0, -0.34, 1.95), (0, -0.34, 1.88)], 0.026, "aco_claro", 0.08)
lathe([(0.12, 0.0), (0.125, 0.02), (0.05, 0.06), (0.028, 0.1)], (0, -0.34, 1.8), "aco_claro", 16)
lathe([(0.108, 0), (0.108, 0.003)], (0, -0.34, 1.796), "ferro", 16)
for x in (-0.12, 0.12):
    rod([(0, 0, 0.98), (x, 0, 0.98)], 0.02, "aco_claro", 8)
    lathe([(0.05, 0), (0.05, 0.03)], (x, -0.03, 0.98), "tinta_branca", 8, [("X", 90)])
box((0.26, 0.14, 0.02), (0.3, -0.05, 1.12), "aco_claro", 0.004)
box((0.1, 0.06, 0.045), (0.3, -0.06, 1.15), "tinta_branca", 0.015, None, 2)
export("shower")
# Ralo
lathe([(0.2, 0.0), (0.2, 0.012)], (0, 0, 0), "aco_claro", 18)
for i in range(5):
    w = 2 * math.sqrt(max(0.17 ** 2 - (-0.12 + 0.06 * i) ** 2, 0.0001))
    box((w, 0.022, 0.004), (0, -0.12 + 0.06 * i, 0.013), "preto", 0)
export("drain")

# Toalha no gancho, balde com esfregão e papel higiênico
box((0.5, 0.03, 0.03), (0, 0, 0), "aco_claro", 0.004)
for i, (x, mat) in enumerate(((-0.12, "lencol"), (0.14, "la"))):
    box((0.2, 0.05, 0.5 - 0.08 * i), (x, -0.035, -0.23 + 0.04 * i), mat, 0.02, None, 2)
export("towels")
lathe([(0.13, 0.0), (0.17, 0.28), (0.18, 0.29), (0.16, 0.28), (0.12, 0.04)], (0, 0, 0), "aco_claro", 16)
rod([(0.02, 0.02, 0.05), (0.16, 0.2, 1.15)], 0.016, "madeira_clara", 6)
ball(0.1, (0.015, 0.015, 0.12), "lencol", 2)
export("mop")
lathe([(0.05, -0.05), (0.05, 0.05)], (0, 0, 0), "papel", 14, [("Y", 90)])
rod([(-0.07, 0, 0), (0.07, 0, 0)], 0.01, "aco_claro", 6)
export("paper_roll")

# ---------- Saída ----------

# Elevador de carga: moldura de 4,6 m
for side in (-1, 1):
    box((0.5, 0.9, 2.9), (side * 2.2, 0, 1.45), "aco_parede", 0.03)
    box((0.12, 0.96, 2.6), (side * 1.94, 0, 1.3), "ferro", 0.01)
    box((0.62, 1.02, 0.24), (side * 2.2, 0, 0.12), "aco_parede", 0.02)
    box((0.14, 0.05, 1.5), (side * 2.24, -0.455, 1.5), "luz_fria", 0.01)
    for z in (0.75, 1.5, 2.25):
        box((0.26, 0.05, 0.05), (side * 2.24, -0.475, z), "ferro", 0.006)
box((4.9, 0.95, 0.5), (0, 0, 2.75), "aco_parede", 0.03)
box((3.9, 0.7, 0.08), (0, 0, 2.48), "ferro", 0)
for i in range(3):
    lathe([(0.1, 0), (0.1, 0.03)], (-0.42 + 0.42 * i, -0.47, 2.75), "ferro", 14, [("X", 90)])
box((3.9, 0.96, 0.02), (0, 0, 0.012), "aco", 0)
export("elevator")
# Folha do elevador, 1,95 m
box((1.95, 0.12, 2.42), (0, 0, 1.22), "persiana", 0.012)
box((0.12, 0.18, 2.42), (-0.92, 0, 1.22), "aco", 0.015)
box((1.95, 0.16, 0.2), (0, 0, 0.1), "aco", 0.012)
box((1.95, 0.16, 0.14), (0, 0, 1.3), "aco", 0.012)
export("elevator_door")
# Cabine: grade no fundo, atrás das folhas
for i in range(9):
    rod([(-1.85 + 0.4625 * i, 0, 0), (-1.85 + 0.4625 * i, 0, 2.4)], 0.02, "ferro", 6)
for z in (0.05, 0.8, 1.6, 2.38):
    box((3.8, 0.05, 0.05), (0, 0, z), "ferro", 0)
export("elevator_cage")
# Painel de chamada
box((0.34, 0.12, 0.56), (0, 0, 1.12), "aco_claro", 0.02)
box((0.12, 0.1, 0.9), (0, 0.02, 0.45), "aco", 0.012)
lathe([(0.075, 0), (0.07, 0.03)], (0, -0.06, 1.22), "luz_quente", 14, [("X", 90)])
lathe([(0.05, 0), (0.05, 0.02)], (0, -0.06, 1.02), "ferro", 14, [("X", 90)])
export("call_panel")

# Mesa de guerra: tampo aceso com a maquete do prédio
for x in (-0.95, 0.95):
    for y in (-0.5, 0.5):
        box((0.12, 0.12, 0.66), (x, y, 0.33), "aco", 0.015)
box((2.3, 1.36, 0.14), (0, 0, 0.7), "aco", 0.025)
box((2.06, 1.12, 0.02), (0, 0, 0.775), "tela", 0)
box((1.9, 0.9, 0.3), (0, 0, 0.45), "ferro", 0.02)
for x, y, w, d, h in ((-0.5, 0.1, 0.44, 0.34, 0.2), (0.05, 0.22, 0.34, 0.26, 0.13), (0.1, -0.2, 0.3, 0.3, 0.09),
                      (0.55, 0.05, 0.3, 0.44, 0.16), (-0.42, -0.3, 0.26, 0.2, 0.08)):
    box((w, d, h), (x, y, 0.785 + h / 2), "concreto", 0.008)
for x, y in ((-0.7, -0.38), (-0.6, -0.4), (0.78, -0.36), (0.3, -0.42)):
    lathe([(0.028, 0), (0.028, 0.012), (0.01, 0.03), (0.02, 0.075), (0.0, 0.09)], (x, y, 0.785), "latao", 8)
export("war_table")

# Quadro de missões
box((2.5, 0.07, 1.36), (0, 0, 0), "madeira", 0.02)
box((2.34, 0.03, 1.2), (0, -0.035, 0), "la", 0)
for i, (x, z, w, h, t) in enumerate(((-0.86, 0.2, 0.44, 0.58, 4), (-0.32, 0.26, 0.42, 0.5, -3), (0.2, 0.18, 0.46, 0.62, 2),
                                     (0.8, 0.24, 0.5, 0.5, -4), (-0.66, -0.36, 0.5, 0.34, -2), (0.0, -0.36, 0.52, 0.32, 3),
                                     (0.76, -0.34, 0.44, 0.36, 1))):
    box((w, 0.012, h), (x, -0.056 - 0.002 * i, z), "papel", 0, [("Y", t)])
    lathe([(0.02, 0), (0.02, 0.02)], (x, -0.065, z + h * 0.42), "latao", 8, [("X", 90)])
export("mission_board")

# Cabideiro de armas: 2,2 m, cinco vagas
box((2.2, 0.08, 1.3), (0, 0.04, 0), "aco", 0.015)
for z in (-0.42, 0.26):
    box((2.1, 0.16, 0.07), (0, -0.06, z), "madeira", 0.01)
for i in range(6):
    box((0.03, 0.12, 0.07), (-1.0 + 0.4 * i, -0.17, 0.26), "latao", 0.006)
export("weapon_rack")

# Mochila no gancho
soft((0.38, 0.22, 0.46), (0, -0.1, 0), "chapa", 0.07)
soft((0.3, 0.12, 0.2), (0, -0.24, -0.08), "chapa", 0.045)
box((0.4, 0.24, 0.06), (0, -0.1, 0.16), "couro_preto", 0.015)
soft((0.42, 0.14, 0.13), (0, -0.1, 0.29), "la", 0.06)
rod([(0, 0.02, 0.26), (0, 0.02, 0.36)], 0.012, "ferro", 6)
export("backpack")

# Supino: banco, suporte e barra com anilhas
box((0.42, 1.25, 0.1), (0, 0.05, 0.42), "couro_preto", 0.03)
for y in (-0.42, 0.5):
    box((0.34, 0.06, 0.37), (0, y, 0.185), "aco", 0.01)
box((0.06, 1.1, 0.06), (0, 0.04, 0.05), "aco", 0.01)
for x in (-0.42, 0.42):
    box((0.07, 0.07, 0.95), (x, 0.5, 0.475), "aco", 0.012)
    box((0.09, 0.16, 0.05), (x, 0.47, 0.95), "aco", 0.012)
    box((0.12, 0.5, 0.05), (x, 0.45, 0.025), "aco", 0.012)
rod([(-0.92, 0.45, 1.0), (0.92, 0.45, 1.0)], 0.02, "aco_claro", 8)
for side in (-1, 1):
    for x, r in ((0.6, 0.23), (0.67, 0.23), (0.74, 0.17)):
        lathe([(r, -0.025), (r, 0.025)], (side * x, 0.45, 1.0), "ferro", 18, [("Y", 90)])
export("bench_press")

# Placar do treino
box((2.7, 0.1, 1.7), (0, 0, 0), "aco", 0.02)
box((2.5, 0.04, 1.5), (0, -0.045, 0), "preto", 0)
for z in (0.42, 0.14, -0.14, -0.42):
    box((2.34, 0.012, 0.012), (0, -0.068, z), "aco_claro", 0)
box((2.0, 0.14, 0.09), (0, -0.05, 0.9), "luz_quente", 0.02)
for x in (-0.9, 0.9):
    box((0.06, 0.12, 0.2), (x, 0.0, 0.92), "ferro", 0.008)
export("scoreboard")

# Placa de piso molhado, preta e branca
for side in (-1, 1):
    box((0.36, 0.025, 0.62), (0, side * 0.11, 0.3), "tinta_branca", 0.01, [("X", side * -20)])
    box((0.26, 0.01, 0.3), (0, side * 0.125, 0.33), "preto", 0, [("X", side * -20)])
export("wet_sign")

# Jornal aberto
for side in (-1, 1):
    box((0.3, 0.008, 0.42), (side * 0.148, -0.02 + 0.01, 0), "papel", 0, [("Z", side * 14)])
    for i in range(6):
        box((0.22, 0.004, 0.014), (side * 0.15, -0.02 - 0.0, 0.14 - 0.052 * i), "ferro", 0, [("Z", side * 14)])
export("newspaper")

# Cesto de roupa
lathe([(0.2, 0.0), (0.26, 0.42), (0.28, 0.43), (0.24, 0.4), (0.22, 0.3)], (0, 0, 0), "aco_claro", 14)
soft((0.36, 0.34, 0.2), (0.0, 0.0, 0.38), "la", 0.09, [("Z", 25)], 0.05)
soft((0.28, 0.24, 0.16), (0.06, -0.05, 0.47), "lencol", 0.07, [("Z", -20)], 0.04)
export("laundry")

# Cilindros de gás num berço
for i in range(3):
    x = -0.36 + 0.36 * i
    lathe([(0.0, 0.03), (0.15, 0.03), (0.155, 0.06), (0.155, 1.05), (0.13, 1.17), (0.06, 1.24), (0.045, 1.3)], (x, 0, 0),
          "chapa", 16)
    lathe([(0.157, 0.86), (0.157, 0.96)], (x, 0, 0), "tinta_branca", 16, None, True)
    lathe([(0.04, 1.29), (0.04, 1.36), (0.07, 1.37), (0.07, 1.4)], (x, 0, 0), "latao", 10)
box((1.2, 0.4, 0.05), (0, 0, 0.025), "aco", 0.01)
for z in (0.42, 0.75):
    box((1.2, 0.03, 0.06), (0, -0.17, z), "aco", 0.008)
    box((1.2, 0.03, 0.06), (0, 0.17, z), "aco", 0.008)
for x in (-0.58, 0.58):
    box((0.05, 0.38, 0.8), (x, 0, 0.4), "aco", 0.008)
export("gas_rack")

# Quadro-negro com a formação da equipe
box((1.3, 0.06, 0.86), (0, 0, 0), "madeira", 0.015)
box((1.18, 0.03, 0.74), (0, -0.025, 0), "preto", 0)
for x, z in ((0.0, 0.2), (-0.26, 0.02), (0.26, 0.02), (-0.13, -0.2), (0.13, -0.2)):
    lathe([(0.045, 0), (0.045, 0.006)], (x, -0.04, z), "tinta_branca", 14, [("X", 90)])
rod([(0.0, -0.045, 0.2), (0.4, -0.045, 0.28)], 0.008, "tinta_branca", 4)
rod([(0.33, -0.045, 0.31), (0.4, -0.045, 0.28), (0.34, -0.045, 0.22)], 0.008, "tinta_branca", 4)
rod([(-0.26, -0.045, 0.02), (-0.46, -0.045, -0.14)], 0.008, "tinta_branca", 4)
rod([(-0.45, -0.045, -0.05), (-0.46, -0.045, -0.14), (-0.37, -0.045, -0.14)], 0.008, "tinta_branca", 4)
box((0.5, 0.08, 0.03), (0.2, -0.05, -0.42), "madeira", 0.006)
export("blackboard")

# Rádio de campanha com antena
box((0.62, 0.34, 0.42), (0, 0, 0.21), "chapa", 0.02)
box((0.54, 0.02, 0.34), (0, -0.172, 0.21), "aco_claro", 0.006)
for x in (-0.17, 0.0):
    lathe([(0.065, 0), (0.065, 0.02)], (x, -0.18, 0.28), "papel", 16, [("X", 90)])
    rod([(x, -0.204, 0.265), (x + 0.03, -0.204, 0.315)], 0.005, "preto", 4)
for i in range(4):
    lathe([(0.028, 0), (0.024, 0.03)], (-0.2 + 0.11 * i, -0.18, 0.12), "ferro", 10, [("X", 90)])
for i in range(4):
    box((0.1, 0.008, 0.01), (0.19, -0.185, 0.22 + 0.03 * i), "preto", 0)
rod([(0.24, 0.1, 0.42), (0.26, 0.11, 1.35)], [0.014, 0.005], "aco_claro", 6)
export("radio")

# Máquina de lavar
box((0.72, 0.66, 0.88), (0, 0, 0.46), "louca", 0.03, None, 2)
box((0.66, 0.6, 0.05), (0, 0, 0.025), "ferro", 0)
box((0.66, 0.02, 0.12), (0, -0.332, 0.79), "aco_claro", 0.008)
lathe([(0.04, 0), (0.034, 0.03)], (0.2, -0.34, 0.79), "ferro", 14, [("X", 90)])
for x in (-0.22, -0.12):
    lathe([(0.018, 0), (0.018, 0.014)], (x, -0.34, 0.79), "ferro", 8, [("X", 90)])
lathe([(0.24, 0), (0.24, 0.03), (0.2, 0.045)], (0, -0.325, 0.43), "aco_claro", 26, [("X", 90)])
lathe([(0.185, 0), (0.12, 0.03), (0.0, 0.04)], (0, -0.365, 0.43), "agua", 22, [("X", 90)], True)
export("washer")
