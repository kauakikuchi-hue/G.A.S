"""Maleta do agente 5 -> maleta.glb: maleta com cruz nas costas e tesoura no colete.

Medidas do corpo em T-pose: o agente olha para -y, a esquerda dele é +x.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from pecas import HOLE, POLYMER, STEEL, box, export, material, rod  # noqa: E402

WHITE = material("branco", (0.62, 0.62, 0.62), 0.0, 0.8)

# Maleta larga e baixa, com zíper, cantoneiras e alça.
box(0.125, 0.222, 0.345, 0.520, 0.250, POLYMER, 0.018)
box(0.168, 0.180, 0.341, 0.524, 0.255, STEEL, 0.004)
for side in (-1, 1):
    for low in (0.350, 0.482):
        box(0.214, 0.226, low, low + 0.034, 0.036, STEEL, 0.004, side * 0.100)
rod([(-0.050, 0.172, 0.515), (-0.044, 0.172, 0.552), (0.044, 0.172, 0.552), (0.050, 0.172, 0.515)],
    0.009, STEEL)
# Cruz virada para trás: é o que se vê de cima.
box(0.220, 0.2265, 0.388, 0.478, 0.030, WHITE, 0.001)
box(0.220, 0.2265, 0.418, 0.448, 0.090, WHITE, 0.001)
# Alças.
for side in (-1, 1):
    rod([(side * 0.080, 0.135, 0.505), (side * 0.084, 0.092, 0.588), (side * 0.082, 0.035, 0.602)],
        0.011, POLYMER)
# Tesoura no bolso do peito: duas argolas e a haste.
for side in (-1, 1):
    ring = [
        (0.080 + side * 0.017 + 0.013 * math.cos(a), -0.134, 0.508 + 0.017 * math.sin(a))
        for a in [math.tau * i / 14 for i in range(15)]
    ]
    rod(ring, 0.0042, STEEL, 6)
    rod([(0.080 + side * 0.010, -0.134, 0.492), (0.080, -0.134, 0.462)], 0.0050, STEEL, 6)
box(-0.146, -0.112, 0.408, 0.470, 0.050, POLYMER, 0.006, 0.080)
box(-0.150, -0.144, 0.428, 0.434, 0.050, HOLE, 0, 0.080)
export(os.path.join(HERE, "maleta.glb"), "maleta")
