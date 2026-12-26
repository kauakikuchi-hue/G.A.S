"""Os objetos em que a equipe trabalha na missão. Mesma saída e mesmo jeito de usar de pecas.py.

    blender -b --factory-startup --python art_source/bunker/trabalhos.py [-- nome nome]

Cada peça cabe nos quadrados dela, com a frente em +z e a origem no meio, no chão. O que se mexe é uma
peça à parte, com a origem no eixo; onde ela fica e quanto gira está em data/work/. A régua de luzes é
feita pelo jogo: aqui fica só o apoio dela.
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montar import *  # noqa: E402,F403
import bmesh  # noqa: E402

random.seed(7)


def wheel(radius, mat="aco_claro", spokes=4, thick=0.02):
    """Volante de frente, com o eixo na origem."""
    ring = [(radius * math.cos(i * math.tau / 24), radius * math.sin(i * math.tau / 24), 0.0) for i in range(25)]
    rod(p3(ring), thick, mat, 7)
    for i in range(spokes):
        a = i * math.tau / spokes + 0.4
        tube((0, 0, 0), (radius * math.cos(a), radius * math.sin(a), 0), thick * 0.72, mat, 6)
    turned([(thick * 2.4, -0.02), (thick * 2.4, 0.03), (thick * 1.6, 0.045)], (0, 0, 0), "ferro", 10, "z")


def dial(x, y, z, radius):
    turned([(radius * 1.16, 0), (radius * 1.16, 0.03), (radius, 0.032)], (x, y, z), "ferro", 18, "z")
    turned([(radius, 0.0), (radius, 0.034)], (x, y, z), "louca", 18, "z")


def feet(wide, deep, y=0.04, size=0.1):
    for x in (-wide / 2, wide / 2):
        for z in (-deep / 2, deep / 2):
            bx((size, y, size), (x, y / 2, z), "ferro", 0)


# ---------- Contratempos ----------

for z in (-0.3, 0.3):
    bx((1.8, 0.12, 0.1), (0, 0.06, z), "ferro", 0.01)
bx((1.72, 0.2, 0.7), (0, 0.22, 0), "aco_fundo", 0.02)
bx((0.78, 0.46, 0.5), (-0.44, 0.55, -0.02), "aco_sala", 0.03)
for i in range(6):
    bx((0.05, 0.2, 0.56), (-0.72 + 0.112 * i, 0.87, -0.02), "aco_claro", 0.008)
bx((0.7, 0.06, 0.4), (-0.44, 0.99, -0.02), "cano_sala", 0.02)
bend(p3([(-0.66, 0.99, -0.16), (-0.66, 1.3, -0.16), (-0.9, 1.3, -0.16)]), 0.045, "ferro", 0.08, 8)
turned([(0.08, 0), (0.08, 0.2)], (-0.66, 1.03, -0.16), "cano_sala", 12)
turned([(0.2, 0), (0.25, 0.03), (0.25, 0.44), (0.2, 0.48)], (-0.03, 0.57, -0.02), "cano_sala", 20, "x")
for i in range(5):
    turned([(0.262, 0), (0.262, 0.025)], (0.05 + 0.08 * i, 0.57, -0.02), "aco_fundo", 20, "x")
bx((0.4, 0.86, 0.5), (0.66, 0.75, -0.06), "aco_sala", 0.025)
bx((0.34, 0.5, 0.02), (0.66, 0.66, 0.195), "aco_fundo", 0.008)
dial(0.58, 0.8, 0.2, 0.055)
dial(0.74, 0.8, 0.2, 0.055)
for i in range(3):
    bx((0.06, 0.09, 0.03), (0.56 + 0.1 * i, 0.6, 0.21), ("ferro", "aco_claro", "ferro")[i], 0.006)
bend(p3([(0.46, 0.5, 0.2), (0.3, 0.5, 0.3), (0.12, 0.34, 0.3)]), 0.022, "borracha", 0.08, 7)
done("gerador")
wheel(0.25, "aco_claro", 6, 0.026)
done("gerador_roda")

bend(p3([(-0.4, 0, -0.06), (-0.4, 0.55, -0.06), (0.4, 0.55, -0.06), (0.4, 0, -0.06)]), 0.13, "cano_sala", 0.16, 14)
for x in (-0.4, 0.4):
    turned([(0.19, 0), (0.19, 0.05)], (x, 0.0, -0.06), "aco_sala", 16)
    turned([(0.18, 0), (0.18, 0.045)], (x, 0.26, -0.06), "aco_sala", 16)
turned([(0.18, 0), (0.2, 0.03), (0.2, 0.33), (0.18, 0.36)], (-0.18, 0.55, -0.06), "aco_sala", 18, "x")
turned([(0.13, 0), (0.13, 0.08), (0.07, 0.12), (0.045, 0.32)], (0, 0.55, 0.1), "aco_claro", 14, "z")
tube((0.27, 0.6, -0.06), (0.27, 0.86, -0.06), 0.025, "aco_claro", 7)
dial(0.27, 0.95, -0.08, 0.09)
tube((-0.2, 0.66, -0.1), (-0.2, 1.02, -0.1), 0.02, "ferro", 6)
bx((0.36, 0.2, 0.025), (-0.2, 1.05, -0.08), "tinta_branca", 0.006)
bx((0.26, 0.03, 0.006), (-0.2, 1.08, -0.066), "ferro", 0)
bx((0.18, 0.03, 0.006), (-0.23, 1.02, -0.066), "ferro", 0)
done("valvula")
wheel(0.23, "aco_claro", 5, 0.024)
done("volante")

bx((0.94, 0.06, 0.6), (0, 0.03, -0.08), "aco_fundo", 0.01)
for i, x in enumerate((-0.3, 0.0, 0.3)):
    turned([(0.135, 0), (0.135, 0.86), (0.1, 0.97), (0.05, 1.01), (0.05, 1.07)], (x, 0.06, -0.14),
           ("chapa", "aco_claro", "chapa")[i], 16)
    turned([(0.07, 0), (0.07, 0.06)], (x, 1.12, -0.14), "ferro", 10)
for y in (0.36, 0.8):
    bx((0.9, 0.05, 0.03), (0, y, 0.01), "aco_sala", 0)
for x in (-0.45, 0.45):
    bx((0.05, 1.0, 0.3), (x, 0.52, -0.14), "aco_sala", 0.006)
bend(p3([(-0.3, 1.2, -0.14), (-0.3, 1.28, -0.14), (0.3, 1.28, -0.14), (0.3, 1.2, -0.14)]), 0.02, "latao", 0.05, 7)
bend(p3([(0.0, 1.28, -0.14), (0.0, 1.28, 0.1), (0.0, 0.62, 0.1), (0.0, 0.62, 0.2)]), 0.026, "latao", 0.07, 8)
turned([(0.06, 0), (0.06, 0.06), (0.03, 0.1)], (0, 0.62, 0.16), "latao", 12, "z")
done("valvula_gas")

bx((0.76, 0.1, 0.56), (0, 0.05, -0.04), "ferro", 0.01)
bx((0.7, 0.9, 0.46), (0, 0.53, -0.06), "aco_sala", 0.02)
bx((0.6, 0.36, 0.02), (0, 0.34, 0.175), "aco_fundo", 0.01)
bx((0.05, 0.12, 0.03), (0.22, 0.36, 0.19), "aco_claro", 0.006)
bx((0.7, 0.05, 0.34), (0, 0.98, 0.04), "aco_claro", 0.01, 0, 24)
bx((0.3, 0.2, 0.02), (-0.14, 0.72, 0.176), "tela_sala", 0.004)
for i in range(6):
    bx((0.045, 0.045, 0.02), (0.1 + 0.075 * (i % 3), 0.77 - 0.08 * (i // 3), 0.178), ("ferro", "aco_claro")[i % 2], 0.004)
tube((0, 0.98, -0.16), (0, 1.62, -0.16), 0.035, "aco_claro", 8)
for side in (-1, 1):
    # A corneta sai do mastro e abre para o lado e para a frente.
    parts = len(oficina.parts)
    turned([(0.05, 0), (0.06, 0.1), (0.11, 0.22), (0.2, 0.32), (0.205, 0.335)], (0, 0, 0), "aco_claro", 18, "z", True)
    turned([(0.2, 0.3), (0.2, 0.301)], (0, 0, 0), "preto", 18, "z")
    turned([(0.065, -0.1), (0.075, -0.08), (0.075, 0.02)], (0, 0, 0), "ferro", 12, "z")
    turn = Matrix.Translation((side * 0.07, 1.5, -0.12)) @ Matrix.Rotation(math.radians(side * 52), 4, "Y")
    for part in oficina.parts[parts:]:
        part.data.transform(FLIP @ turn @ FLIP.inverted())
done("central_alarme")

for x in (-0.28, 0.28):
    bx((0.07, 0.6, 0.07), (x, 0.3, -0.14), "ferro", 0)
    bx((0.12, 0.03, 0.4), (x, 0.015, -0.1), "ferro", 0)
bx((0.76, 0.86, 0.24), (0, 0.9, -0.14), "aco_sala", 0.015)
bx((0.66, 0.74, 0.02), (0, 0.9, -0.025), "aco_fundo", 0)
for row in range(2):
    for i in range(5):
        bx((0.075, 0.13, 0.05), (-0.22 + 0.11 * i, 1.06 - 0.2 * row, 0.0), "louca", 0.008)
        bx((0.05, 0.035, 0.02), (-0.22 + 0.11 * i, 1.06 - 0.2 * row, 0.03), "ferro", 0)
bx((0.36, 0.8, 0.025), (-0.5, 0.9, 0.12), "aco_claro", 0.008, -62)
bx((0.18, 0.2, 0.06), (0.0, 0.62, 0.0), "ferro", 0.01)
for x in (-0.18, 0.0, 0.18):
    tube((x, 0.5, -0.14), (x, 0.0, -0.14), 0.026, "aco_claro", 7)
done("caixa_luz")
turned([(0.03, -0.12), (0.03, 0.12)], (0, 0, 0), "aco_claro", 10, "x")
for x in (-0.1, 0.1):
    bx((0.025, 0.26, 0.03), (x, 0.13, 0.0), "aco_claro", 0.004)
tube((-0.13, 0.27, 0), (0.13, 0.27, 0), 0.028, "borracha", 9)
done("alavanca")

# ---------- Módulos ----------

bx((0.34, 0.05, 0.34), (0, 0.025, 0), "ferro", 0.008)
bx((0.14, 0.8, 0.14), (0, 0.44, 0), "aco_sala", 0.02)
bx((0.22, 0.26, 0.22), (0, 0.9, 0), "aco_fundo", 0.03)
for yaw in range(4):
    a = math.radians(yaw * 90)
    turned([(0.05, 0), (0.05, 0.02), (0.03, 0.022)], (0, 0, 0), "vidro_sala", 12, "z")
    turn = Matrix.Translation((0.11 * math.sin(a), 0.62, 0.11 * math.cos(a))) @ Matrix.Rotation(a, 4, "Y")
    oficina.parts[-1].data.transform(FLIP @ turn @ Matrix.Translation((0, 0, -0.04)) @ FLIP.inverted())
done("poste_laser")

for x in (-0.24, 0.24):
    turned([(0.07, -0.03), (0.07, 0.03)], (x, 0.07, 0.16), "borracha", 12, "x")
    turned([(0.07, -0.03), (0.07, 0.03)], (x, 0.07, -0.22), "borracha", 12, "x")
bx((0.62, 0.72, 0.48), (0, 0.48, -0.04), "chapa", 0.03)
bx((0.54, 0.6, 0.02), (0, 0.49, 0.2), "aco_fundo", 0.01)
dial(-0.08, 0.56, 0.21, 0.15)
for i in range(3):
    turned([(0.03, 0), (0.026, 0.03)], (0.18, 0.66 - 0.1 * i, 0.21), ("ferro", "aco_claro", "ferro")[i], 10, "z")
bend(p3([(-0.26, 0.8, -0.24), (-0.26, 0.98, -0.3), (0.26, 0.98, -0.3), (0.26, 0.8, -0.24)]), 0.02, "aco_claro", 0.05, 7)
tube((0.2, 0.84, -0.1), (0.2, 1.36, -0.1), 0.018, "aco_claro", 7)
turned([(0.05, 0), (0.07, 0.03), (0.07, 0.14), (0.05, 0.17)], (0.2, 1.36, -0.1), "aco_sala", 14)
for i in range(4):
    turned([(0.074, 0), (0.074, 0.012)], (0.2, 1.395 + 0.03 * i, -0.1), "ferro", 14)
bend(p3([(0.31, 0.4, 0.0), (0.42, 0.4, 0.02), (0.42, 0.9, 0.0), (0.24, 1.2, -0.08)]), 0.018, "borracha", 0.08, 7)
done("leitor_gas")
bx((0.018, 0.13, 0.008), (0, 0.055, 0), "ferro", 0)
turned([(0.022, 0), (0.022, 0.014)], (0, 0, 0), "ferro", 10, "z")
done("ponteiro")

bx((0.84, 1.14, 0.06), (0, 0.6, -0.4), "aco_sala", 0.012)
for x in (-0.4, 0.4):
    bx((0.06, 1.14, 0.5), (x, 0.6, -0.16), "aco_sala", 0.012)
for y in (0.06, 1.16):
    bx((0.86, 0.08, 0.52), (0, y, -0.16), "aco_claro", 0.012)
bx((0.74, 1.04, 0.02), (0, 0.6, -0.36), "preto", 0)
turned([(0.34, 0), (0.34, 0.03), (0.3, 0.032)], (0, 0.6, -0.34), "aco_fundo", 22, "z")
turned([(0.2, 0), (0.2, 0.16), (0.23, 0.17), (0.23, 0.2)], (0, 1.18, -0.16), "aco_claro", 18)
done("duto_ar")
for i in range(5):
    a = i * math.tau / 5
    tube((0, 0, 0), (0.3 * math.cos(a), 0.3 * math.sin(a), 0), 0.05, "aco_claro", 5)
turned([(0.08, -0.03), (0.08, 0.04), (0.05, 0.06)], (0, 0, 0), "ferro", 12, "z")
done("duto_helice")
bx((0.74, 0.05, 0.03), (0.37, -0.49, 0), "aco_claro", 0.006)
bx((0.74, 0.05, 0.03), (0.37, 0.49, 0), "aco_claro", 0.006)
for x in (0.025, 0.715):
    bx((0.05, 1.02, 0.03), (x, 0, 0), "aco_claro", 0.006)
for i in range(9):
    bx((0.68, 0.012, 0.07), (0.37, -0.41 + 0.102 * i, 0), "aco_sala", 0, 0, 38)
bx((0.04, 0.14, 0.05), (0.68, 0, 0.03), "ferro", 0.006)
done("duto_grade")

bx((1.6, 0.08, 0.86), (0, 0.04, 0), "ferro", 0.01)
bx((1.5, 1.3, 0.12), (0, 0.72, -0.34), "aco_sala", 0.03)
for x in (-0.68, 0.68):
    bx((0.14, 1.3, 0.8), (x, 0.72, 0), "aco_sala", 0.03)
for y in (0.13, 1.31):
    bx((1.5, 0.12, 0.8), (0, y, 0), "aco_sala", 0.03)
bx((1.24, 1.08, 0.02), (0, 0.72, -0.26), "preto", 0)
bx((1.22, 0.03, 0.6), (0, 0.72, -0.02), "aco_claro", 0.004)
for i in range(7):
    bx((0.15, 0.1 + 0.05 * (i % 3), 0.24), (-0.48 + 0.16 * i, 0.25 + 0.025 * (i % 3), 0.0),
       ("papel", "peca_arquivo", "papel")[i % 3], 0.006, 3 * (i % 3))
for x in (-0.36, 0.1):
    bx((0.34, 0.16, 0.26), (x, 0.82, 0.0), "chapa", 0.012)
# A bomba amarrada em cima, com os fios descendo pela lateral.
for i in range(4):
    turned([(0.055, 0), (0.055, 0.42)], (-0.55, 1.43 + 0.1 * (i // 2), 0.0 - 0.115 * (i % 2)), "peca_arquivo", 10, "x")
for x in (-0.46, -0.24):
    bx((0.04, 0.24, 0.26), (x, 1.48, -0.055), "borracha", 0.02)
bx((0.3, 0.16, 0.24), (0.08, 1.45, -0.05), "aco_fundo", 0.015)
bend(p3([(-0.13, 1.5, 0.0), (-0.02, 1.62, 0.02), (0.05, 1.54, 0.0)]), 0.013, "borracha", 0.05, 6)
bend(p3([(0.2, 1.5, 0.05), (0.5, 1.5, 0.1), (0.76, 1.2, 0.2), (0.77, 0.5, 0.2)]), 0.013, "borracha", 0.09, 6)
done("cofre")
bx((1.2, 1.04, 0.12), (0.6, 0, 0), "aco_claro", 0.03)
bx((1.0, 0.84, 0.03), (0.6, 0, 0.07), "aco_sala", 0.012)
for y in (-0.36, 0.36):
    turned([(0.05, -0.1), (0.05, 0.1)], (0.02, y, 0.05), "ferro", 10)
dial(0.95, 0.14, 0.08, 0.075)
turned([(0.09, 0), (0.09, 0.04), (0.05, 0.07)], (0.55, 0, 0.08), "ferro", 14, "z")
done("cofre_porta")

for x in (-0.36, 0.36):
    tube((x, 0.0, 0.16), (x * 0.92, 1.5, -0.12), 0.026, "aco_claro", 7)
tube((0, 0.0, -0.4), (0, 1.36, -0.14), 0.024, "aco_claro", 7)
bx((0.94, 0.72, 0.04), (0, 1.06, 0.0), "aco_fundo", 0.01, 0, -11)
bx((0.86, 0.64, 0.008), (0, 1.06, 0.026), "papel", 0, 0, -11)


def ink(x, y, w, h):
    """Traço do desenho técnico, deitado na folha."""
    bx((w, h, 0.004), (0, 0, 0), "ferro", 0)
    turn = Matrix.Translation((0, 1.06, 0.032)) @ Matrix.Rotation(math.radians(-11), 4, "X") @ Matrix.Translation((x, y, 0))
    oficina.parts[-1].data.transform(FLIP @ turn @ FLIP.inverted())


for x, y, w, h in ((-0.16, 0.2, 0.36, 0.014), (-0.16, -0.16, 0.36, 0.014), (-0.335, 0.02, 0.014, 0.37), (0.015, 0.02, 0.014, 0.37),
                   (-0.16, 0.02, 0.2, 0.01), (-0.16, 0.02, 0.01, 0.2), (0.1, 0.02, 0.16, 0.012), (0.18, 0.1, 0.012, 0.16),
                   (0.27, 0.18, 0.2, 0.012), (0.3, 0.02, 0.14, 0.05), (0.3, -0.08, 0.14, 0.012), (0.3, -0.13, 0.1, 0.012),
                   (0.27, -0.24, 0.24, 0.05)):
    ink(x, y, w, h)
turned([(0.075, 0.0), (0.075, 0.004)], (0, 0, 0), "ferro", 18, "z")
oficina.parts[-1].data.transform(FLIP @ Matrix.Translation((-0.16, 1.08, 0.03)) @ Matrix.Rotation(math.radians(-11), 4, "X") @ FLIP.inverted())
bx((0.94, 0.04, 0.16), (0, 0.68, 0.13), "aco_sala", 0.008)
bend(p3([(-0.4, 1.38, -0.06), (-0.4, 1.6, 0.0), (-0.1, 1.6, 0.26)]), 0.014, "ferro", 0.07, 6)
turned([(0.03, 0.09), (0.09, 0.0)], (-0.06, 1.5, 0.3), "aco_sala", 14)
turned([(0.06, 0.012), (0.06, 0.013)], (-0.06, 1.5, 0.3), "tela_sala", 12)
done("quadro_diagrama")

turned([(0.26, 0), (0.26, 0.04), (0.2, 0.06)], (0, 0, 0), "ferro", 18)
bx((0.14, 1.5, 0.14), (0, 0.78, -0.02), "aco_sala", 0.02)
bx((0.38, 0.46, 0.2), (0, 0.86, 0.12), "aco_fundo", 0.02)
bx((0.32, 0.22, 0.02), (0, 0.8, 0.225), "aco_claro", 0.006)
for i in range(6):
    bx((0.05, 0.05, 0.02), (-0.09 + 0.09 * (i % 3), 0.84 - 0.08 * (i // 3), 0.236), "ferro", 0.004)
bend(p3([(0.12, 0.66, 0.1), (0.16, 0.3, 0.1), (0.08, 0.06, 0.06)]), 0.016, "borracha", 0.06, 6)
turned([(0.1, 0), (0.1, 0.05), (0.06, 0.07)], (0, 1.52, -0.02), "aco_claro", 14)
done("poste_camera")
bx((0.3, 0.26, 0.56), (0, 0.0, 0.02), "aco_claro", 0.03)
bx((0.36, 0.04, 0.68), (0, 0.16, -0.04), "aco_sala", 0.01)
turned([(0.1, -0.36), (0.12, -0.34), (0.12, -0.2)], (0, 0, 0), "ferro", 16, "z")
turned([(0.075, -0.375), (0.085, -0.35)], (0, 0, 0), "luz_vermelha", 14, "z")
bx((0.12, 0.14, 0.12), (0, -0.18, 0.02), "ferro", 0.01)
done("cabeca_camera")

# ---------- Saída ----------

for x in (-0.76, 0.76):
    bx((0.1, 1.06, 0.12), (x, 0.55, -0.1), "aco_sala", 0.012)
    bx((0.14, 0.05, 0.8), (x, 0.025, -0.02), "ferro", 0.006)
    tube((x, 0.9, -0.12), (x, 0.06, -0.38), 0.03, "aco_sala", 7)
    tube((x, 0.9, -0.08), (x, 0.06, 0.3), 0.03, "aco_sala", 7)
bx((1.56, 0.08, 0.1), (0, 1.08, -0.1), "aco_claro", 0.012)
turned([(0.05, 0), (0.05, 1.46)], (-0.73, 0.62, -0.1), "aco_claro", 12, "x")
turned([(0.31, 0), (0.31, 0.03), (0.2, 0.035), (0.2, 0.62), (0.31, 0.625), (0.31, 0.66)], (-0.62, 0.62, -0.1), "aco_sala", 22, "x")
for i in range(13):
    turned([(0.225, 0), (0.245, 0.011), (0.245, 0.03), (0.225, 0.041)], (-0.575 + 0.044 * i, 0.62, -0.1), "ferro", 18, "x")
tube((-0.36, 0.62, 0.14), (-0.36, 0.0, 0.42), 0.02, "ferro", 7)
bx((0.62, 0.62, 0.34), (0.36, 0.62, -0.06), "aco_fundo", 0.03)
done("guincho")
kit("cog-a", (0, 0, -0.13), 0, (0.62, 0.62, 0.5), "peca_cano")
turned([(0.08, -0.14), (0.08, 0.0)], (0, 0, 0), "aco_claro", 12, "z")
bx((0.075, 0.4, 0.045), (0, 0.18, 0), "aco_claro", 0.012)
turned([(0.075, -0.03), (0.075, 0.035)], (0, 0, 0), "ferro", 12, "z")
turned([(0.028, 0), (0.028, 0.07), (0.045, 0.075), (0.045, 0.22), (0.03, 0.235)], (0, 0.34, 0.01), "borracha", 12, "z")
done("manivela")

WIDE = 3.76
bx((WIDE, 0.1, 0.62), (0, 0.05, -0.04), "ferro", 0.01)
bx((WIDE, 0.62, 0.56), (0, 0.4, -0.08), "aco_sala", 0.02)
for k in range(3):
    x = (k - 1) * 1.22
    bx((1.12, 0.5, 0.02), (x, 0.38, 0.205), "aco_fundo", 0.01)
    bx((1.14, 0.05, 0.46), (x, 0.78, 0.02), "aco_claro", 0.012, 0, 16)
    for side in (-0.44, 0.44):
        bx((0.12, 0.05, 0.02), (x + side, 0.24, 0.22), "ferro", 0.004)
for k in range(3):
    x = (k - 1) * 1.22
    bx((1.1, 0.5, 0.14), (x, 1.04, -0.26), "aco_sala", 0.02)
    bx((0.96, 0.34, 0.02), (x, 1.03, -0.18), "aco_fundo", 0.01)
    bx((0.62, 0.06, 0.3), (x, 1.31, -0.26), "aco_claro", 0.012)
    bend(p3([(x - 0.44, 0.8, -0.2), (x - 0.5, 0.95, -0.36), (x - 0.4, 1.2, -0.36)]), 0.018, "borracha", 0.05, 6)
done("painel_senha")

turned([(0.17, 0), (0.17, 0.05), (0.14, 0.07), (0.13, 0.08)], (0, 0, 0), "ferro", 22)
turned([(0.12, 0.05), (0.12, 0.13), (0.105, 0.15)], (0, 0, 0), "aco_claro", 12)
bx((0.03, 0.012, 0.1), (0, 0.152, -0.05), "tinta_branca", 0)
done("botao_giro")

bx((0.56, 0.05, 0.5), (0, 0.025, -0.02), "ferro", 0.01)
bx((0.3, 0.92, 0.26), (0, 0.5, -0.04), "aco_sala", 0.025)
bx((0.46, 0.42, 0.16), (0, 1.06, -0.02), "aco_claro", 0.025, 0, -24)


def on_head(x, y, build):
    """Põe uma peça na face inclinada do posto."""
    first = len(oficina.parts)
    build()
    turn = Matrix.Translation((0, 1.06, -0.02)) @ Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Translation((x, y, 0.082))
    for part in oficina.parts[first:]:
        part.data.transform(FLIP @ turn @ FLIP.inverted())


on_head(0, -0.03, lambda: turned([(0.115, 0), (0.115, 0.02), (0.095, 0.022)], (0, 0, 0), "ferro", 20, "z"))
on_head(0, -0.03, lambda: turned([(0.092, 0), (0.092, 0.05), (0.08, 0.06)], (0, 0, 0), "aco_sala", 20, "z"))


def arrow():
    mesh = bmesh.new()
    points = [(-0.05, 0.02), (0.05, 0.02), (0.0, -0.05)]
    mesh.faces.new([mesh.verts.new((x, -0.064, y)) for x, y in points])
    oficina.add(mesh, "tinta_branca")


on_head(0, -0.03, arrow)
bend(p3([(0.1, 0.3, 0.06), (0.24, 0.2, 0.1), (0.26, 0.0, 0.1)]), 0.02, "borracha", 0.07, 7)
done("posto_elevador")

bx((0.6, 0.05, 0.46), (0, 0.025, -0.04), "ferro", 0.01)
bx((0.4, 1.0, 0.24), (0, 0.55, -0.08), "aco_sala", 0.025)
bx((0.5, 0.5, 0.18), (0, 1.02, -0.04), "aco_fundo", 0.02)
bx((0.36, 0.16, 0.02), (0, 1.13, 0.055), "tela_sala", 0.004)
for i in range(9):
    bx((0.06, 0.045, 0.02), (-0.09 + 0.09 * (i % 3), 0.99 - 0.062 * (i // 3), 0.058), ("aco_claro", "tinta_branca")[i == 8], 0.005)
# A tampa de baixo aberta, com os fios puxados para fora.
bx((0.3, 0.34, 0.02), (0, 0.5, 0.045), "preto", 0)
bx((0.3, 0.34, 0.02), (-0.24, 0.5, 0.17), "aco_claro", 0.006, -66)
for i in range(5):
    x = -0.1 + 0.05 * i
    bend(p3([(x, 0.62, 0.05), (x + 0.03, 0.56 - 0.03 * (i % 2), 0.16), (x - 0.02, 0.42, 0.13), (x, 0.36, 0.05)]), 0.009,
         ("borracha", "papel", "latao")[i % 3], 0.05, 5)
done("terminal_porta")

# ---------- Entulho e caixas ----------


def chunk(size, at, turn):
    """Pedaço de concreto: casca de pontos soltos numa caixa."""
    mesh = bmesh.new()
    for i in range(16):
        spot = [random.uniform(-0.5, 0.5) for _ in range(3)]
        spot[random.randrange(3)] = random.choice((-0.5, 0.5))
        mesh.verts.new([a * b for a, b in zip(spot, size)])
    found = bmesh.ops.convex_hull(mesh, input=mesh.verts[:])
    loose = [v for v in found["geom_interior"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.delete(mesh, geom=loose, context="VERTS")
    oficina.spun(mesh, (at[0], -at[2], at[1]), [("Z", turn)])
    oficina.add(mesh, "concreto")


for i, (size, rods) in enumerate((((0.95, 0.7, 0.6), 2), ((0.7, 0.62, 0.5), 0), ((1.15, 0.5, 0.36), 3))):
    chunk(size, (0, size[2] * 0.5, 0), 20 * i)
    for k in range(rods):
        z = -0.14 + 0.14 * k
        bend(p3([(size[0] * 0.2, size[2] * 0.55, z), (size[0] * 0.62, size[2] * 0.6, z), (size[0] * 0.72, size[2] * (0.9 + 0.2 * k), z + 0.05)]),
             0.014, "ferro", 0.06, 5)
    done("entulho_%d" % (i + 1))

bx((0.92, 0.4, 0.58), (0, 0.22, 0), "aco_sala", 0.02)
for x in (-0.36, 0.36):
    bx((0.07, 0.42, 0.61), (x, 0.22, 0), "aco_fundo", 0.012)
for x in (-0.36, 0.36):
    for z in (-0.24, 0.24):
        bx((0.12, 0.03, 0.1), (x, 0.015, z), "ferro", 0)
bx((0.82, 0.02, 0.48), (0, 0.415, 0), "preto", 0)
bx((0.14, 0.12, 0.04), (0, 0.34, 0.3), "aco_claro", 0.01)
for x in (-0.47, 0.47):
    bend(p3([(x, 0.3, -0.1), (x * 1.09, 0.24, -0.1), (x * 1.09, 0.24, 0.1), (x, 0.3, 0.1)]), 0.014, "aco_claro", 0.03, 6)
done("bau")
# A dobradiça fica na origem, atrás.
bx((0.94, 0.12, 0.6), (0, 0.05, 0.3), "aco_claro", 0.025)
for x in (-0.36, 0.36):
    bx((0.075, 0.14, 0.63), (x, 0.05, 0.3), "aco_fundo", 0.012)
bx((0.12, 0.1, 0.04), (0, 0.0, 0.61), "ferro", 0.008)
done("bau_tampa")

# ---------- Cartão ----------

bx((0.5, 0.34, 0.03), (0, 0, 0), "tinta_branca", 0.012)
for z in (-0.018, 0.018):
    bx((0.5, 0.06, 0.004), (0, 0.09, z), "ferro", 0)
    bx((0.12, 0.13, 0.004), (-0.15, -0.05, z), "ferro", 0)
    for i in range(3):
        bx((0.2 - 0.04 * i, 0.018, 0.004), (0.09, -0.01 - 0.045 * i, z), "ferro", 0)
bend(p3([(-0.05, 0.16, 0), (-0.09, 0.32, 0), (0.09, 0.32, 0), (0.05, 0.16, 0)]), 0.012, "borracha", 0.05, 6)
done("cartao")

# ---------- Dinheiro ----------

# Maço de notas: três camadas tortas, com a moldura clara da nota de cima e a cinta de papel.
for i, (turn, slide) in enumerate(((0, 0.0), (5, 0.012), (-3, -0.008))):
    bx((0.4, 0.036, 0.2), (slide, 0.02 + 0.039 * i, 0), "nota", 0.004, turn)
for x in (-0.12, 0.12):
    bx((0.11, 0.004, 0.13), (x - 0.008, 0.118, 0), "nota_escura", 0, -3)
bx((0.085, 0.126, 0.212), (-0.008, 0.061, 0), "louca", 0.003, -3)
done("maco")

# ---------- Rádio da pista ----------

# De campanha, em pé no chão: alto-falante, mostrador, alça, antena de vareta e o fone largado do
# lado. A lâmpada da ponta da antena é feita pelo jogo, em (-0.27, 1.5, -0.1).
bx((0.7, 0.05, 0.36), (0, 0.025, 0), "ferro", 0.012)
bx((0.64, 0.46, 0.3), (0, 0.27, 0), "aco_sala", 0.03)
bx((0.56, 0.37, 0.02), (0, 0.28, 0.155), "aco_claro", 0.01)
turned([(0.125, 0), (0.125, 0.018), (0.108, 0.024)], (-0.13, 0.28, 0.165), "ferro", 22, "z")
for i in range(4):
    bx((0.18 - 0.035 * abs(i - 1.5), 0.013, 0.01), (-0.13, 0.22 + 0.04 * i, 0.19), "aco_claro", 0)
dial(0.13, 0.355, 0.165, 0.062)
bx((0.008, 0.045, 0.006), (0.145, 0.37, 0.2), "ferro", 0, 0, 0)
for i in range(3):
    turned([(0.028, 0), (0.024, 0.032)], (0.055 + 0.075 * i, 0.2, 0.165), "ferro", 12, "z")
bend(p3([(-0.18, 0.49, 0), (-0.18, 0.59, 0), (0.18, 0.59, 0), (0.18, 0.49, 0)]), 0.016, "ferro", 0.06, 7)
turned([(0.034, 0), (0.034, 0.05), (0.018, 0.09)], (-0.25, 0.5, -0.08), "aco_claro", 12)
tube((-0.25, 0.56, -0.08), (-0.27, 1.5, -0.1), 0.01, "aco_claro", 6)
bend(p3([(0.32, 0.2, 0.08), (0.44, 0.16, 0.12), (0.5, 0.03, 0.2), (0.5, 0.03, 0.3)]), 0.013, "borracha", 0.07, 6)
bx((0.3, 0.045, 0.055), (0.5, 0.05, 0.36), "ferro", 0.018, 28)
for side in (-1, 1):
    a = math.radians(28)
    bx((0.085, 0.075, 0.085), (0.5 + side * 0.13 * math.cos(a), 0.045, 0.36 - side * 0.13 * math.sin(a)), "ferro", 0.02, 28)
done("radio_campo")
