"""Rádio do agente 3 -> radio.glb: caixa nas costas com antena e microfone no peito.

Aqui as medidas são as do corpo em T-pose: o agente olha para -y, a esquerda dele é +x.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from pecas import HOLE, POLYMER, STEEL, box, export, rod  # noqa: E402

# Caixa, tampa, bolsos dos lados e placa de botões.
box(0.128, 0.212, 0.335, 0.545, 0.176, POLYMER, 0.012)
box(0.124, 0.216, 0.530, 0.566, 0.184, STEEL, 0.008)
for side in (-1, 1):
    box(0.138, 0.202, 0.445, 0.515, 0.030, POLYMER, 0.006, side * 0.098)
    box(0.138, 0.202, 0.350, 0.425, 0.030, POLYMER, 0.006, side * 0.098)
    box(0.206, 0.216, 0.345, 0.530, 0.014, STEEL, 0.002, side * 0.052)
box(0.208, 0.218, 0.455, 0.515, 0.070, STEEL, 0.004)
for i in range(3):
    box(0.216, 0.220, 0.468 + i * 0.014, 0.474 + i * 0.014, 0.050, HOLE, 0)
box(0.150, 0.172, 0.562, 0.584, 0.022, STEEL, 0.004, 0.050)
box(0.150, 0.172, 0.562, 0.578, 0.022, STEEL, 0.004, 0.016)
# Antena do lado direito dele, com mola na base, um pouco para trás.
rod([(-0.062, 0.182, 0.560), (-0.062, 0.184, 0.600)], 0.013, STEEL)
rod([(-0.062, 0.184, 0.598), (-0.063, 0.188, 0.640)], 0.0095, POLYMER)
rod([(-0.063, 0.188, 0.636), (-0.068, 0.220, 0.960)], 0.0052, POLYMER, 6)
rod([(-0.068, 0.219, 0.950), (-0.068, 0.223, 0.985)], 0.0085, STEEL)
# Alças que sobem para os ombros.
for side in (-1, 1):
    rod([(side * 0.070, 0.135, 0.545), (side * 0.080, 0.085, 0.590), (side * 0.082, 0.035, 0.602)],
        0.011, POLYMER)
# Microfone no peito esquerdo e fio enrolado.
box(-0.148, -0.112, 0.470, 0.540, 0.046, STEEL, 0.007, 0.082)
for i in range(4):
    box(-0.151, -0.146, 0.496 + i * 0.010, 0.501 + i * 0.010, 0.030, HOLE, 0, 0.082)
cord = []
for i in range(61):
    t = i / 60
    x = 0.082 - 0.060 * math.sin(t * math.pi * 0.5) + 0.012 * math.sin(t * math.pi)
    z = 0.470 - 0.085 * math.sin(t * math.pi * 0.85)
    a = t * math.tau * 11
    cord.append((x + 0.0065 * math.cos(a), -0.138 + 0.0065 * math.sin(a), z))
rod(cord, 0.0026, POLYMER, 4)
export(os.path.join(HERE, "radio.glb"), "radio")
