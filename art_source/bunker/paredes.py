"""O que vai preso na parede do fundo, rente ao chão no meio da sala e em cima dos blocos dos
corredores. Mesma saída e mesmo jeito de usar de pecas.py. Na parede, z = 0 é a face dela.

    blender -b --factory-startup --python art_source/bunker/paredes.py [-- nome nome]
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montar import *  # noqa: E402,F403
import bmesh  # noqa: E402

random.seed(4)


def blade(angle, height, out, long, wide):
    """Pá de ventilador na parede, com o meio a `out` do eixo."""
    bx((long, wide, 0.014), (0, 0, 0), "aco_claro", 0.004)
    turn = Matrix.Translation((0, height, 0.12)) @ Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((out, 0, 0))
    part = oficina.parts[-1]
    part.data.transform(FLIP @ turn @ Matrix.Rotation(math.radians(26), 4, "X") @ FLIP.inverted())


# ---------- Parede: por baixo do cano, até 1,1 m ----------

bx((0.72, 0.8, 0.2), (-0.36, 0.68, 0.1), "aco_sala", 0.015)
bx((0.62, 0.7, 0.03), (-0.36, 0.68, 0.205), "aco_claro", 0.012)
bx((0.05, 0.14, 0.03), (-0.12, 0.68, 0.23), "ferro", 0.006)
bx((0.2, 0.2, 0.006), (-0.44, 0.84, 0.224), "tinta_branca", 0)
bx((0.42, 0.5, 0.16), (0.46, 0.8, 0.08), "aco_sala", 0.012)
for i in range(3):
    bx((0.26, 0.05, 0.02), (0.46, 0.68 + 0.12 * i, 0.165), ("ferro", "tela_sala", "ferro")[i], 0.004)
for x, y in ((-0.56, 1.08), (-0.36, 1.08), (-0.16, 1.08), (0.4, 1.05), (0.54, 1.05)):
    tube((x, y - 0.03, 0.08), (x, 1.24, 0.08), 0.022, "aco_claro", 7)
tube((-0.36, 0.28, 0.06), (-0.36, 0.0, 0.06), 0.03, "aco_claro", 7)
done("quadro_eletrico")

bx((1.1, 0.72, 0.1), (0, 0.62, 0.05), "aco_sala", 0.015)
bx((0.96, 0.58, 0.02), (0, 0.62, 0.095), "preto", 0)
for i in range(7):
    bx((0.96, 0.012, 0.09), (0, 0.37 + 0.083 * i, 0.12), "aco_claro", 0, 0, 38)
for x in (-0.5, 0.5):
    for y in (0.32, 0.92):
        turned([(0.02, 0), (0.016, 0.014)], (x, y, 0.1), "ferro", 6, "z")
done("grelha")

turned([(0.52, 0), (0.52, 0.22), (0.45, 0.24), (0.45, 0.05)], (0, 0.6, 0.0), "aco_sala", 24, "z")
turned([(0.45, 0.051), (0.45, 0.052)], (0, 0.6, 0.0), "preto", 24, "z")
for i in range(5):
    blade(i * math.tau / 5, 0.6, 0.26, 0.32, 0.17)
turned([(0.1, 0.05), (0.1, 0.17), (0.06, 0.19)], (0, 0.6, 0.0), "ferro", 14, "z")
for i in range(-3, 4):
    half = math.sqrt(0.46 ** 2 - (0.125 * i) ** 2)
    tube((-half, 0.6 + 0.125 * i, 0.215), (half, 0.6 + 0.125 * i, 0.215), 0.009, "aco_fundo", 5)
done("exaustor")

for i, x in enumerate((-0.44, -0.12, 0.2)):
    turned([(0.13, 0), (0.13, 0.74), (0.1, 0.84), (0.045, 0.88), (0.045, 0.96)], (x, 0.02, 0.17),
           ("chapa", "aco_claro", "chapa")[i], 14)
    turned([(0.07, 0.95), (0.07, 0.99)], (x, 0.02, 0.17), "ferro", 10)
for y in (0.34, 0.72):
    bx((1.0, 0.05, 0.03), (-0.12, y, 0.31), "aco_sala", 0)
    for x in (-0.62, 0.38):
        bx((0.03, 0.05, 0.31), (x, y, 0.155), "aco_sala", 0)
bend(p3([(0.2, 0.98, 0.17), (0.2, 1.08, 0.17), (0.56, 1.08, 0.1), (0.56, 1.24, 0.1)]), 0.016, "aco_claro", 0.06, 6)
done("cilindros")

kit("pipe-large-valve", (0, 1.32, 0.24), 0, 0.44, "peca_cano")
bx((0.34, 0.3, 0.03), (0.0, 0.92, 0.02), "tinta_branca", 0.004)
bx((0.26, 0.05, 0.01), (0.0, 0.98, 0.037), "ferro", 0)
bx((0.2, 0.04, 0.01), (-0.03, 0.88, 0.037), "ferro", 0)
done("registro")

bx((2.2, 0.06, 0.34), (0, 0.42, 0.18), "madeira_clara", 0.012)
for x in (-0.9, 0.9):
    bx((0.06, 0.4, 0.3), (x, 0.2, 0.18), "ferro", 0)
soft((0.5, 0.28, 0.3), (-0.5, -0.19, 0.6), "chapa", 0.1)
bx((0.3, 0.2, 0.24), (0.45, 0.55, 0.18), "peca_arquivo", 0.01, 10)
done("banco")

# ---------- Parede sem cano: até 1,75 m ----------

for i in range(5):
    x = -1.0 + 0.5 * i
    bx((0.48, 1.6, 0.34), (x, 0.86, 0.17), "chapa", 0.012)
    bx((0.42, 1.48, 0.02), (x, 0.86, 0.345), "chapa", 0.01)
    for k in range(3):
        bx((0.24, 0.018, 0.012), (x, 1.36 + 0.055 * k, 0.357), "ferro", 0)
    bx((0.03, 0.12, 0.03), (x + 0.16, 0.9, 0.365), "aco_claro", 0.004)
    bx((0.12, 0.06, 0.006), (x, 1.2, 0.357), "papel", 0)
bx((2.5, 0.08, 0.36), (0, 0.04, 0.17), "ferro", 0)
soft((0.46, 0.26, 0.2), (-0.6, -0.17, 1.76), "la", 0.08)
bx((0.4, 0.16, 0.28), (0.5, 1.74, 0.16), "peca_arquivo", 0.008, 7)
done("armarios")

bx((2.0, 0.84, 0.04), (0, 1.2, 0.02), "aco_fundo", 0.008)
for i in range(11):
    x = -0.9 + 0.18 * i
    y = 1.5 - 0.03 * (i % 2)
    size = 0.2 + 0.07 * (i * 7 % 4)
    tube((x, y, 0.06), (x, y - size, 0.06), 0.014 + 0.006 * (i % 3), ("aco_claro", "ferro", "madeira_clara")[i % 3], 6)
    bx((0.08 + 0.03 * (i % 2), 0.05, 0.03), (x, y - (size if i % 2 else 0), 0.065), "aco_claro", 0.006)
bx((1.9, 0.04, 0.2), (0, 0.86, 0.1), "aco_sala", 0.006)
for i, x in enumerate((-0.7, -0.44, 0.1, 0.62)):
    bx((0.18, 0.14, 0.14), (x, 0.95, 0.1), ("chapa", "peca_arquivo", "ferro", "chapa")[i], 0.012)
done("ferramentas")

for x in (-0.62, 0.62):
    from_x = len(oficina.parts)
    from_base("sink")
    for part in oficina.parts[from_x:]:
        part.data.transform(FLIP @ Matrix.Translation((x, 0, 0.25)) @ FLIP.inverted())
    from_x = len(oficina.parts)
    from_base("mirror")
    for part in oficina.parts[from_x:]:
        part.data.transform(FLIP @ Matrix.Translation((x, 1.42, 0.03)) @ Matrix.Diagonal((0.9, 0.72, 1, 1)) @ FLIP.inverted())
done("pias")

bx((1.7, 0.86, 0.05), (0, 1.24, 0.025), "madeira", 0.012)
bx((1.6, 0.76, 0.02), (0, 1.24, 0.045), "la", 0)
for i in range(9):
    w, h = random.uniform(0.18, 0.28), random.uniform(0.2, 0.3)
    x, y = -0.62 + 0.31 * (i % 5), 1.42 - 0.36 * (i // 5)
    bx((w, h, 0.006), (x + random.uniform(-0.03, 0.03), y, 0.06 + 0.002 * (i % 2)), "papel", 0)
    for k in range(3):
        bx((w * 0.7, 0.012, 0.003), (x, y + 0.06 - 0.05 * k, 0.067), "ferro", 0)
    turned([(0.014, 0), (0.014, 0.012)], (x, y + h / 2 - 0.02, 0.064), "aco_claro", 7, "z")
done("quadro_avisos")

for y in (0.92, 1.36):
    bx((2.1, 0.05, 0.32), (0, y, 0.17), "aco_sala", 0.008)
    for x in (-0.85, 0.0, 0.85):
        bx((0.04, 0.2, 0.26), (x, y - 0.1, 0.14), "aco_fundo", 0)
x = -0.96
while x < 0.8:
    for y in (0.945, 1.385):
        w, h = random.uniform(0.2, 0.34), random.uniform(0.16, 0.3)
        if random.random() < 0.82:
            bx((w, h, 0.24), (x + w / 2, y + h / 2, 0.17), random.choice(("peca_arquivo", "chapa", "aco_claro")), 0.01,
               random.uniform(-5, 5))
    x += 0.36
done("prateleira_parede")

bx((2.0, 0.08, 0.1), (0, 1.62, 0.05), "aco_fundo", 0)
for i, x in enumerate((-0.68, 0.0, 0.68)):
    bx((0.62, 0.46, 0.07), (x, 1.3, 0.11), "aco_sala", 0.015)
    bx((0.54, 0.37, 0.01), (x, 1.31, 0.148), "tela_sala", 0)
    bx((0.05, 0.12, 0.05), (x, 1.56, 0.08), "aco_fundo", 0)
bx((1.8, 0.05, 0.3), (0, 0.8, 0.15), "aco_sala", 0.008)
for i in range(12):
    bx((0.07, 0.03, 0.07), (-0.6 + 0.11 * i, 0.835, 0.17), ("ferro", "aco_claro", "tinta_branca")[i % 3], 0.006)
for x in (-0.8, 0.8):
    bx((0.05, 0.3, 0.26), (x, 0.64, 0.13), "aco_fundo", 0)
done("telas_parede")

# ---------- Meio da sala, rente ao chão ----------


def ring_plate(half, radius, y, mat, sides=48):
    """Chapa quadrada com furo redondo."""
    mesh = bmesh.new()
    inner, outer = [], []
    for i in range(sides):
        a = i * math.tau / sides
        c, s = math.cos(a), math.sin(a)
        k = half / max(abs(c), abs(s))
        inner.append(mesh.verts.new((radius * c, radius * s, y)))
        outer.append(mesh.verts.new((k * c, k * s, y)))
    for i in range(sides):
        j = (i + 1) % sides
        mesh.faces.new((inner[i], outer[i], outer[j], inner[j]))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    if mesh.faces[:][0].normal.z < 0:
        bmesh.ops.reverse_faces(mesh, faces=mesh.faces)
    oficina.add(mesh, mat)


ring_plate(1.5, 1.38, 0.0, "aco_sala")
sides, mesh = 40, bmesh.new()
low = [mesh.verts.new((1.38 * math.cos(i * math.tau / sides), 1.38 * math.sin(i * math.tau / sides), -1.3)) for i in range(sides)]
high = [mesh.verts.new((1.38 * math.cos(i * math.tau / sides), 1.38 * math.sin(i * math.tau / sides), 0.0)) for i in range(sides)]
for i in range(sides):
    j = (i + 1) % sides
    mesh.faces.new((low[j], low[i], high[i], high[j]))
mesh.faces.new(low)
oficina.add(mesh, "aco_fundo")
kit("cog-a", (-0.42, -0.42, 0.3), 8, (1.8, 1.3, 1.8), "peca_cano")
kit("cog-c", (0.72, -0.66, -0.6), 0, (1.35, 1.3, 1.35), "peca_cano")
turned([(1.49, 0.0), (1.46, 0.035), (1.36, 0.03), (1.34, -0.02)], (0, 0, 0), "aco_claro", 48, None, True)
for i in range(-4, 5):
    o = i * 0.32
    half = math.sqrt(max(1.38 ** 2 - o * o, 0))
    bx((0.045, 0.05, half * 2), (o, -0.02, 0), "aco_sala", 0)
for o in (-0.7, 0.0, 0.7):
    bx((math.sqrt(1.38 ** 2 - o * o) * 2, 0.05, 0.06), (0, -0.03, o), "aco_sala", 0)
done("poco")

bx((3.0, 0.02, 3.0), (0, 0.004, 0), "aco_fundo", 0)
for x in (-0.66, 0.66):
    for z in (-0.66, 0.66):
        bx((1.26, 0.02, 1.26), (x, 0.014, z), "aco_sala", 0.01)
for side in range(4):
    a = side * 90
    c, s = round(math.cos(math.radians(a))), round(math.sin(math.radians(a)))
    for i in range(9):
        t = -1.28 + 0.32 * i
        bx((0.16, 0.006, 0.12), (t * c + 1.41 * s, 0.017, -t * s + 1.41 * c), "tinta_branca", 0, a)
for x in (-1.36, 1.36):
    for z in (-1.36, 1.36):
        turned([(0.07, 0.01), (0.06, 0.035)], (x, 0, z), "aco_claro", 10)
done("plataforma")

bx((1.5, 0.02, 1.5), (0, 0.004, 0), "aco_sala", 0)
bx((1.3, 0.01, 1.3), (0, 0.012, 0), "preto", 0)
for i in range(9):
    bx((0.05, 0.02, 1.3), (-0.6 + 0.15 * i, 0.016, 0), "aco_claro", 0)
done("ralo")

# ---------- Em cima dos blocos dos corredores ----------


def fan(x, z, size):
    bx((size, 0.34, size), (x, 0.17, z), "aco_sala", 0.03)
    turned([(size * 0.4, 0.34), (size * 0.4, 0.39), (size * 0.36, 0.4)], (x, 0, z), "aco_fundo", 20)
    turned([(size * 0.35, 0.395), (size * 0.35, 0.396)], (x, 0, z), "preto", 20)
    for i in range(4):
        a = i * math.pi / 4
        tube((x - size * 0.37 * math.cos(a), 0.41, z - size * 0.37 * math.sin(a)),
             (x + size * 0.37 * math.cos(a), 0.41, z + size * 0.37 * math.sin(a)), 0.014, "aco_claro", 5)


def pipes(length, z, radius, y=0.0):
    x = -length / 2
    while x < length / 2 - 0.1:
        step = min(2.0, length / 2 - x)
        kit("pipe-large-long", (x + step / 2, y, z), 0, (step / 2, radius * 2, radius * 2), "peca_cano")
        x += step
    for x in (-length / 2 + 0.3, length / 2 - 0.3):
        bx((0.1, 0.06, radius * 2.4), (x, 0.03, z), "aco_fundo", 0)


pipes(9.8, -0.95, 0.24)
pipes(9.8, -0.4, 0.17)
kit("pipe-large-valve", (-2.6, -0.02, -0.95), 0, 0.56, "peca_cano")
bx((6.4, 0.42, 0.62), (-1.4, 0.21, 0.62), "aco_sala", 0.02)
for x in (-3.8, -2.2, -0.6, 1.0):
    bx((0.05, 0.46, 0.66), (x, 0.22, 0.62), "aco_fundo", 0)
bx((0.7, 0.28, 0.02), (-3.0, 0.21, 0.94), "persiana_sala", 0)
bx((0.7, 0.28, 0.02), (0.2, 0.21, 0.94), "persiana_sala", 0)
fan(3.0, 0.7, 1.2)
fan(4.5, 0.7, 1.0)
done("topo_11x4")

for name, half in (("topo_5x5", 2.5), ("topo_4x4", 2.0)):
    pipes(half * 2 - 1.2, -half + 0.95, 0.22)
    pipes(half * 2 - 1.2, -half + 1.42, 0.14)
    fan(half - 1.35, half - 1.3, 1.25)
    bx((half - 0.6, 0.36, 0.7), (-half * 0.42, 0.18, half - 1.3), "aco_sala", 0.02)
    bx((0.6, 0.24, 0.02), (-half * 0.42, 0.18, half - 0.94), "persiana_sala", 0)
    done(name)

pipes(3.0, -0.55, 0.2)
fan(1.0, 0.3, 1.1)
bx((1.5, 0.32, 0.6), (-0.8, 0.16, 0.35), "aco_sala", 0.02)
done("topo_4x2")
pipes(2.2, -0.75, 0.2)
fan(0.45, 0.5, 1.15)
bx((0.62, 0.3, 0.9), (-0.72, 0.15, 0.5), "aco_sala", 0.02)
done("topo_3x3")
