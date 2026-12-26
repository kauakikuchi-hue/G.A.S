"""O que o barman põe no balcão. Uma peça por item, em levels/lobby/props/goods/.

O nome do arquivo é o `prop` do item em data/. Metros do jogo, frente em -y, apoiada em z = 0.

    blender -b --factory-startup --python art_source/clube/mercadoria.py
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True

# As ferramentas e as cores são as dos móveis; aqui só não se refazem os móveis.
source = open(os.path.join(HERE, "moveis.py"), encoding="utf-8").read()
exec(source.split('\nstool("stool"')[0].replace("__file__", repr(os.path.join(HERE, "moveis.py"))))
OUT = os.path.join(OUT, "goods")

RUBBER = material("borracha", (0.020, 0.021, 0.024), 0.62)
STEEL = material("aco", (0.30, 0.32, 0.35), 0.32, 0.75)
OLIVE = material("lata", (0.075, 0.070, 0.082), 0.6, 0.15)
CROSS = material("cruz", (0.62, 0.030, 0.030), 0.5)
CLOTH = material("lona", (0.055, 0.055, 0.052), 0.9)
GAS = material("gas", (0.42, 0.06, 0.92), 0.2, 0.0, 1.6)
ICE = material("gelo", (0.30, 0.72, 1.0), 0.15, 0.0, 1.1)
LENS = material("lente", (0.62, 0.10, 1.0), 0.2, 0.0, 1.3)
DOT = material("ponto", (1.0, 0.05, 0.04), 0.3, 0.0, 3.0)
LEAF = material("folha", (0.085, 0.080, 0.092), 0.95)
DRY = material("palha", (0.165, 0.155, 0.175), 0.95)
SPARK = material("faisca", (0.55, 0.80, 1.0), 0.3, 0.0, 3.0)


def bullet(x, y, z, size=1.0, turn=None):
    lathe([(0.013 * size, 0), (0.014 * size, 0.004), (0.014 * size, 0.055 * size), (0.0105 * size, 0.064 * size)],
          (x, y, z), BRASS, 12, turn)
    lathe([(0.0105 * size, 0.060 * size), (0.0100 * size, 0.074 * size), (0.0035 * size, 0.096 * size)],
          (x, y, z), STEEL, 12, turn)


# Munição: lata aberta com a fita saindo
box((0.30, 0.17, 0.17), (0, 0.02, 0.085), OLIVE, 0.012)
box((0.31, 0.18, 0.022), (0, 0.02, 0.165), OLIVE, 0.008)
box((0.27, 0.14, 0.006), (0, 0.02, 0.176), BLACK, 0.0)
box((0.31, 0.012, 0.15), (0, 0.115, 0.245), OLIVE, 0.006, ("X", -14))
box((0.13, 0.004, 0.055), (0, -0.067, 0.085), IVORY, 0.002)
rod([(-0.05, -0.07, 0.15), (-0.05, -0.085, 0.13), (0.05, -0.085, 0.13), (0.05, -0.07, 0.15)], 0.006, STEEL, 6)
for i in range(8):
    bullet(-0.105 + 0.030 * i, 0.02, 0.172, 1.0)
for i in range(3):
    bullet(0.17 + 0.03 * i, -0.09 + 0.012 * i, 0.0, 1.0)
export("ammo")

# Kit médico: maleta de lona com a cruz
box((0.32, 0.15, 0.20), (0, 0, 0.105), CLOTH, 0.030)
box((0.325, 0.155, 0.012), (0, 0, 0.150), RUBBER, 0.004)
rod([(-0.06, 0, 0.20), (-0.055, 0, 0.245), (0.055, 0, 0.245), (0.06, 0, 0.20)], 0.011, RUBBER, 8)
lathe([(0.060, 0.0), (0.062, 0.004), (0.058, 0.010)], (0, -0.072, 0.085), IVORY, 24, ("X", 90))
box((0.074, 0.012, 0.026), (0, -0.082, 0.085), CROSS, 0.002)
box((0.026, 0.012, 0.074), (0, -0.082, 0.085), CROSS, 0.002)
for side in (-1, 1):
    box((0.022, 0.012, 0.05), (side * 0.115, -0.078, 0.150), STEEL, 0.004)
export("medkit")

# Recarga rápida: dois pentes presos com fita, de cabeça trocada
for side in (-1, 1):
    x = 0.033 * side
    box((0.052, 0.085, 0.25), (x, 0, 0.145 + 0.014 * side), RUBBER, 0.010, ("Y", 2.5 * side))
    for k in range(4):
        box((0.054, 0.088, 0.007), (x, 0, 0.085 + 0.035 * k), STEEL, 0.002, ("Y", 2.5 * side))
bullet(0.040, -0.012, 0.285, 1.05, ("X", 78))
bullet(0.040, 0.020, 0.300, 1.05, ("X", 78))
box((0.135, 0.100, 0.052), (0, 0, 0.145), RED, 0.012)
box((0.138, 0.103, 0.010), (0, 0, 0.160), IVORY, 0.002)
export("fast_reload")

# Cápsula de gás: tubo de vidro com gás roxo entre duas tampas
lathe([(0.070, 0.0), (0.076, 0.010), (0.076, 0.045), (0.060, 0.055)], (0, 0, 0), RUBBER, 24)
lathe([(0.052, 0.050), (0.056, 0.060), (0.056, 0.215), (0.052, 0.225)], (0, 0, 0), GAS, 24)
lathe([(0.060, 0.220), (0.076, 0.230), (0.076, 0.262), (0.045, 0.280), (0.022, 0.290), (0.022, 0.312)], (0, 0, 0), RUBBER, 24)
lathe([(0.078, 0.020), (0.080, 0.026), (0.078, 0.032)], (0, 0, 0), BRASS, 24)
lathe([(0.078, 0.240), (0.080, 0.246), (0.078, 0.252)], (0, 0, 0), BRASS, 24)
for i in range(4):
    a = math.tau * (i + 0.5) / 4
    rod([(0.066 * math.cos(a), 0.066 * math.sin(a), 0.04), (0.066 * math.cos(a), 0.066 * math.sin(a), 0.24)], 0.006, STEEL, 6)
lathe([(0.028, 0.0), (0.032, 0.006), (0.032, 0.018), (0.026, 0.024)], (0, 0, 0.312), BRASS, 16)
export("gas_capsule")

# Antídoto: seringa de pé num suporte
box((0.15, 0.10, 0.026), (0, 0, 0.013), RUBBER, 0.008)
box((0.022, 0.022, 0.20), (0.055, 0.02, 0.12), STEEL, 0.004)
box((0.09, 0.018, 0.014), (0.02, 0.01, 0.175), STEEL, 0.004)
lathe([(0.004, 0.032), (0.004, 0.085)], (0, 0, 0), STEEL, 8)
lathe([(0.012, 0.080), (0.030, 0.094), (0.032, 0.100), (0.032, 0.196), (0.030, 0.200)], (0, 0, 0), ICE, 20)
lathe([(0.034, 0.198), (0.048, 0.202), (0.048, 0.210), (0.034, 0.214)], (0, 0, 0), IVORY, 20)
lathe([(0.012, 0.21), (0.012, 0.272), (0.032, 0.276), (0.032, 0.288)], (0, 0, 0), IVORY, 16)
export("antidote")

# Ghillie: capa dobrada coberta de folha e palha
box((0.30, 0.21, 0.085), (0, 0, 0.045), LEAF, 0.028)
box((0.27, 0.18, 0.05), (0.004, 0, 0.105), DRY, 0.022)
seed = 7
for i in range(150):
    seed = (seed * 1103515245 + 12345) % 2147483648
    a = seed / 2147483648
    seed = (seed * 1103515245 + 12345) % 2147483648
    b = seed / 2147483648
    seed = (seed * 1103515245 + 12345) % 2147483648
    c = seed / 2147483648
    x, y = -0.155 + 0.31 * a, -0.11 + 0.22 * b
    high = 0.135 * (1 - 1.1 * max(abs(x) / 0.155, abs(y) / 0.11) ** 4) + 0.01
    lean = 0.030 * (c - 0.5)
    out = 0.022 * (1 if x > 0 else -1)
    rod([(x, y, max(high - 0.012, 0.012)), (x + lean, y - lean, high + 0.022), (x + out + lean, y - 2 * lean, high + 0.008)],
        [0.006, 0.005, 0.001], LEAF if i % 3 else DRY, 4)
box((0.32, 0.032, 0.012), (0, 0.0, 0.140), RUBBER, 0.004)
export("ghillie")

# Mira laser: o módulo de trilho com o ponto aceso
box((0.24, 0.085, 0.030), (0, 0, 0.015), DARK, 0.008)
box((0.20, 0.030, 0.026), (0, 0, 0.045), STEEL, 0.004)
for i in range(6):
    box((0.014, 0.036, 0.010), (-0.080 + 0.032 * i, 0, 0.062), RUBBER, 0.001)
box((0.155, 0.062, 0.070), (0, 0, 0.102), RUBBER, 0.012)
lathe([(0.026, 0.0), (0.028, 0.006), (0.028, 0.030), (0.022, 0.034)], (-0.075, 0, 0.105), STEEL, 18, ("Y", -90))
lathe([(0.014, 0.034), (0.014, 0.040), (0.006, 0.044)], (-0.075, 0, 0.105), DOT, 14, ("Y", -90))
lathe([(0.012, 0.0), (0.013, 0.010), (0.010, 0.012)], (0.03, 0, 0.137), DOT, 12)
box((0.050, 0.004, 0.026), (0.025, -0.032, 0.102), IVORY, 0.001)
export("laser")

# Visão noturna: dois tubos numa tira
box((0.205, 0.105, 0.075), (0, 0.040, 0.105), RUBBER, 0.022)
for side in (-1, 1):
    lathe([(0.036, 0.0), (0.040, 0.010), (0.040, 0.080), (0.046, 0.088), (0.046, 0.120), (0.040, 0.124)],
          (0.052 * side, 0.005, 0.105), RUBBER, 20, ("X", 90))
    lathe([(0.036, 0.120), (0.030, 0.128)], (0.052 * side, 0.005, 0.105), LENS, 20, ("X", 90))
    lathe([(0.047, 0.096), (0.049, 0.102), (0.047, 0.108)], (0.052 * side, 0.005, 0.105), BRASS, 20, ("X", 90))
rod([(-0.10, 0.06, 0.11), (-0.145, 0.12, 0.09), (-0.10, 0.20, 0.07), (0.10, 0.20, 0.07), (0.145, 0.12, 0.09), (0.10, 0.06, 0.11)],
    0.013, CLOTH, 8)
box((0.05, 0.05, 0.05), (0, 0.03, 0.155), STEEL, 0.010)
box((0.17, 0.10, 0.055), (0, -0.02, 0.028), DARK, 0.010)
export("night")

# Bastão de choque, deitado num apoio
for x in (-0.09, 0.09):
    box((0.030, 0.085, 0.050), (x, 0, 0.025), DARK, 0.008)
rod([(-0.20, 0, 0.070), (-0.19, 0, 0.070), (-0.05, 0, 0.070)], [0.022, 0.026, 0.024], RUBBER, 14)
for i in range(5):
    lathe([(0.0265, -0.004), (0.0285, 0.0), (0.0265, 0.004)], (-0.175 + 0.026 * i, 0, 0.070), STEEL, 14, ("Y", 90))
lathe([(0.024, 0), (0.040, 0.006), (0.040, 0.016), (0.022, 0.022)], (-0.052, 0, 0.070), BRASS, 18, ("Y", 90))
rod([(-0.04, 0, 0.070), (0.18, 0, 0.070)], [0.019, 0.017], STEEL, 14)
for i in range(4):
    lathe([(0.020, -0.006), (0.025, 0.0), (0.020, 0.006)], (0.03 + 0.036 * i, 0, 0.070), SPARK, 14, ("Y", 90))
for side in (-1, 1):
    rod([(0.175, 0.010 * side, 0.070), (0.205, 0.016 * side, 0.070), (0.215, 0.008 * side, 0.070)], 0.004, SPARK, 6)
export("shock")

# Colete: placas de borracha com a plaquinha no peito, de pé
outline = [(0.0, 0.0), (0.125, 0.0), (0.135, 0.12), (0.110, 0.185), (0.115, 0.270), (0.070, 0.285), (0.045, 0.215), (0.0, 0.195)]
whole = outline + [(-x, z) for x, z in reversed(outline) if x > 0]
plate(whole, 0.075, (0, 0.03, 0.0), CLOTH, 0.020)
box((0.185, 0.030, 0.110), (0, -0.020, 0.115), RUBBER, 0.014)
box((0.070, 0.008, 0.030), (0, -0.038, 0.140), IVORY, 0.002)
box((0.060, 0.010, 0.022), (0, -0.040, 0.140), BLACK, 0.001)
for x in (-0.066, 0.0, 0.066):
    box((0.050, 0.034, 0.055), (x, -0.030, 0.035), RUBBER, 0.010)
    box((0.052, 0.036, 0.010), (x, -0.031, 0.056), STEEL, 0.002)
for side in (-1, 1):
    rod([(0.088 * side, -0.004, 0.275), (0.092 * side, 0.030, 0.300), (0.088 * side, 0.066, 0.275)], 0.016, RUBBER, 8)
export("vest")

# Botas leves: um par, com a sola clara
for side in (-1, 1):
    x = 0.062 * side
    box((0.078, 0.185, 0.026), (x, -0.012, 0.013), ICE, 0.008)
    box((0.074, 0.170, 0.058), (x, -0.010, 0.052), RUBBER, 0.024)
    lathe([(0.041, 0.060), (0.040, 0.130), (0.046, 0.185), (0.044, 0.200)], (x, 0.040, 0), RUBBER, 16)
    lathe([(0.036, 0.196), (0.036, 0.202)], (x, 0.040, 0), CLOTH, 16)
    for k in range(4):
        rod([(x - 0.026, -0.010 + 0.010 * k, 0.088 + 0.024 * k), (x + 0.026, -0.010 + 0.010 * k, 0.088 + 0.024 * k)], 0.005, IVORY, 6)
    box((0.080, 0.012, 0.040), (x, 0.074, 0.120), ICE, 0.004)
export("boots")

# Bala perfurante: três cartuchos grandes de ponta preta num estojo
box((0.24, 0.13, 0.055), (0, 0, 0.0275), DARK, 0.010)
box((0.215, 0.105, 0.006), (0, 0, 0.056), RED, 0.002)
for i in range(3):
    x = -0.068 + 0.068 * i
    lathe([(0.026, 0.050), (0.027, 0.058), (0.027, 0.175), (0.020, 0.195)], (x, 0, 0), BRASS, 18)
    lathe([(0.020, 0.193), (0.020, 0.215), (0.013, 0.250), (0.003, 0.278)], (x, 0, 0), BLACK, 18)
    lathe([(0.0285, 0.150), (0.0290, 0.156), (0.0285, 0.162)], (x, 0, 0), CROSS, 18)
export("piercing")

# Filtro novo: o cartucho da máscara, com a rosca para cima
lathe([(0.088, 0.0), (0.098, 0.010), (0.098, 0.100), (0.088, 0.112), (0.060, 0.116)], (0, 0, 0), STEEL, 28)
for i in range(3):
    lathe([(0.099, 0.0), (0.104, 0.006), (0.099, 0.012)], (0, 0, 0.022 + 0.030 * i), RUBBER, 28)
lathe([(0.055, 0.112), (0.055, 0.150), (0.048, 0.154)], (0, 0, 0), RUBBER, 24)
for i in range(3):
    lathe([(0.056, 0.0), (0.060, 0.004), (0.056, 0.008)], (0, 0, 0.120 + 0.011 * i), RUBBER, 24)
lathe([(0.040, 0.150), (0.040, 0.156)], (0, 0, 0), GAS, 20)
export("filter")
