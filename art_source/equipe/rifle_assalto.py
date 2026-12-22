"""Rifle de assalto do agente 4 -> rifle_assalto.glb. Mesmo punho e eixos do rifle de precisão."""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from pecas import GLASS, HOLE, POLYMER, STEEL, box, export, solid, tube  # noqa: E402

# Cano curto e quebra-chamas.
tube(0.205, 0.262, 0.034, 0.0085, STEEL, 10)
tube(0.258, 0.292, 0.034, 0.0125, STEEL, 10)
tube(0.289, 0.2926, 0.034, 0.0070, HOLE, 10)
box(0.266, 0.282, 0.031, 0.037, 0.0256, HOLE, 0)
# Caixa da culatra em dois andares e janela de ejeção.
solid([(-0.042, 0.022), (0.085, 0.022), (0.085, 0.050), (-0.042, 0.050)], 0.028, STEEL, 0.002)
solid([(-0.030, 0.004), (0.082, 0.004), (0.082, 0.024), (-0.036, 0.024)], 0.024, POLYMER, 0.002)
box(0.022, 0.056, 0.030, 0.043, 0.002, HOLE, 0, 0.0140)
# Guarda-mão quadriculado com trilhos nos quatro lados.
box(0.082, 0.212, 0.014, 0.052, 0.036, POLYMER, 0.004)
for i in range(6):
    y = 0.092 + i * 0.020
    for side in (-1, 1):
        box(y, y + 0.010, 0.026, 0.041, 0.0030, STEEL, 0, side * 0.0180)
    box(y, y + 0.010, 0.050, 0.055, 0.018, STEEL, 0)
# Coronha retrátil: tubo, corpo e soleira.
tube(-0.090, -0.040, 0.036, 0.010, STEEL, 10)
solid([(-0.128, -0.022), (-0.112, -0.022), (-0.066, 0.020), (-0.066, 0.048), (-0.128, 0.048)],
      0.022, POLYMER, 0.003)
box(-0.136, -0.126, -0.026, 0.050, 0.025, HOLE, 0.003)
# Punho, guarda-mato, gatilho e o carregador curvo.
solid([(0.018, 0.010), (-0.024, 0.010), (-0.040, -0.052), (0.000, -0.054)], 0.026, POLYMER, 0.0045)
box(0.012, 0.050, -0.019, -0.014, 0.011, POLYMER, 0.0012)
solid([(0.027, 0.010), (0.034, 0.010), (0.035, -0.008), (0.031, -0.008)], 0.006, STEEL, 0.0008)
solid([(0.044, 0.008), (0.080, 0.008), (0.086, -0.030), (0.100, -0.066), (0.066, -0.074),
       (0.052, -0.034)], 0.020, STEEL, 0.002)
# Mira curta sobre o trilho.
box(-0.004, 0.052, 0.050, 0.060, 0.018, STEEL, 0.0015)
tube(-0.012, 0.062, 0.076, 0.0165, POLYMER, 12)
tube(0.0610, 0.0626, 0.076, 0.0125, GLASS, 12)
tube(-0.0126, -0.0110, 0.076, 0.0125, GLASS, 12)
box(0.016, 0.034, 0.088, 0.100, 0.014, POLYMER, 0.003)
export(os.path.join(HERE, "rifle_assalto.glb"), "rifle_assalto", 1.08)
