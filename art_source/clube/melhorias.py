"""O objeto de cada melhoria de habilidade, em levels/lobby/props/goods/, e a caixa da troca de
mercadoria. O barman põe no balcão a que está escolhida, e a foto dela é a figura do cartão.

O nome do arquivo é o `id` do caminho em data/paths/. Metros do jogo, frente em -y, em z = 0.

    blender -b --factory-startup --python art_source/clube/melhorias.py
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True

# As ferramentas e as cores são as das outras mercadorias; aqui só não se refazem as peças delas.
source = open(os.path.join(HERE, "mercadoria.py"), encoding="utf-8").read()
exec(source.split("\n# Munição")[0].replace("__file__", repr(os.path.join(HERE, "mercadoria.py"))))

PURPLE = material("roxo", (0.15, 0.045, 0.34), 0.42)
CLOTH_PURPLE = material("pano_roxo", (0.17, 0.05, 0.36), 0.9)
IRON = material("ferro", (0.045, 0.045, 0.052), 0.45, 0.6)
HEALING = material("cura", (0.13, 0.50, 0.92), 0.25)
CORK = material("rolha", (0.30, 0.27, 0.31), 0.9)
GLASS = material("vidro", (0.50, 0.46, 0.58), 0.12)


def ring(radius, thick, at, mat, turn=None, sides=28, stretch=1.0):
    """Argola em pé, de frente para quem compra."""
    mesh = bmesh.new()
    rows = []
    for i in range(sides):
        a = math.tau * i / sides
        middle = Vector((radius * math.cos(a), 0, radius * stretch * math.sin(a)))
        out = Vector((math.cos(a), 0, math.sin(a)))
        rows.append([mesh.verts.new(middle + thick * (out * math.cos(math.tau * k / 8)
                                                      + Vector((0, 1, 0)) * math.sin(math.tau * k / 8)))
                     for k in range(8)])
    for i in range(sides):
        for k in range(8):
            mesh.faces.new((rows[i][k], rows[(i + 1) % sides][k],
                            rows[(i + 1) % sides][(k + 1) % 8], rows[i][(k + 1) % 8]))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    place = Matrix.Translation(at)
    if turn:
        place = place @ Matrix.Rotation(math.radians(turn[1]), 4, turn[0])
    bmesh.ops.transform(mesh, matrix=place, verts=mesh.verts)
    return add(mesh, mat, True)


def star(radius, inner=0.42, points=5):
    return [((radius if i % 2 == 0 else radius * inner) * math.sin(math.pi * i / points),
             (radius if i % 2 == 0 else radius * inner) * math.cos(math.pi * i / points))
            for i in range(points * 2)]


def ball(size, at, mat, sides=24):
    """Bola, ou ovo quando `size` tem três medidas."""
    mesh = bmesh.new()
    bmesh.ops.create_uvsphere(mesh, u_segments=sides, v_segments=sides // 2, radius=1.0)
    shape = size if isinstance(size, tuple) else (size, size, size)
    bmesh.ops.transform(mesh, matrix=Matrix.Translation(at) @ Matrix.Diagonal((*shape, 1)), verts=mesh.verts)
    return add(mesh, mat, True)


def front(profile, at, mat, sides=24):
    """Peça torneada deitada, saindo para a frente."""
    return lathe(profile, at, mat, sides, ("X", 90))


# Força: halter
rod([(-0.12, 0, 0.082), (0.12, 0, 0.082)], 0.017, STEEL, 14)
for side in (-1, 1):
    for x, size in ((0.088, 0.082), (0.130, 0.068)):
        lathe([(size - 0.012, -0.019), (size, -0.010), (size, 0.010), (size - 0.012, 0.019)],
              (side * x, 0, 0.082), RUBBER, 8, ("Y", 90))
    lathe([(0.050, -0.021), (0.050, 0.021)], (side * 0.088, 0, 0.082), PURPLE, 24, ("Y", 90))
    lathe([(0.026, -0.012), (0.026, 0.012)], (side * 0.158, 0, 0.082), STEEL, 16, ("Y", 90))
export("damage")

# Vida: coração almofadado com a batida na frente
mesh = bmesh.new()
rows = []
for k in range(-6, 7):
    lean = math.pi / 2 * k / 6.4
    row = []
    for i in range(48):
        t = math.tau * i / 48
        x = 0.0092 * 16 * math.sin(t) ** 3
        z = 0.0092 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        row.append(mesh.verts.new((x * math.cos(lean), 0.056 * math.sin(lean), 0.162 + 0.02 + (z - 0.02) * math.cos(lean))))
    rows.append(row)
for low, high in zip(rows, rows[1:]):
    for i in range(48):
        j = (i + 1) % 48
        mesh.faces.new((low[i], low[j], high[j], high[i]))
mesh.faces.new(rows[0])
mesh.faces.new(rows[-1])
bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
add(mesh, CROSS, True)
rod([(-0.108, -0.038, 0.185), (-0.050, -0.055, 0.185), (-0.028, -0.055, 0.225), (0.004, -0.055, 0.125),
     (0.030, -0.055, 0.210), (0.044, -0.055, 0.185), (0.108, -0.038, 0.185)], 0.0075, IVORY, 8)
export("health")

# Velocidade: cronômetro
front([(0.108, -0.024), (0.118, -0.014), (0.118, 0.014), (0.108, 0.024)], (0, 0, 0.125), STEEL, 40)
front([(0.098, 0.022), (0.098, 0.027)], (0, 0, 0.125), IVORY, 40)
for i in range(12):
    a = math.tau * i / 12
    box((0.006 if i % 3 else 0.010, 0.004, 0.016 if i % 3 else 0.024),
        (0.080 * math.sin(a), -0.029, 0.125 + 0.080 * math.cos(a)), BLACK, 0.0, ("Y", math.degrees(a)))
rod([(0, -0.032, 0.125), (0.052, -0.032, 0.172)], [0.008, 0.004], CROSS, 8)
front([(0.012, 0.030), (0.012, 0.038)], (0, 0, 0.125), CROSS, 16)
lathe([(0.016, 0.238), (0.016, 0.262), (0.027, 0.264), (0.027, 0.284), (0.022, 0.288)], (0, 0, 0), STEEL, 18)
for side in (-1, 1):
    lathe([(0.010, 0.112), (0.010, 0.132), (0.015, 0.134), (0.015, 0.146)], (0, 0, 0.125), PURPLE, 14, ("Y", 42 * side))
export("speed")

# Tolerância: a máscara de gás
ball((0.105, 0.085, 0.125), (0, 0.02, 0.145), RUBBER, 32)
for side in (-1, 1):
    lathe([(0.044, 0.0), (0.050, 0.006), (0.050, 0.020), (0.042, 0.026)], (0.046 * side, -0.052, 0.172), IRON, 26, ("X", 84))
    lathe([(0.040, 0.024), (0.034, 0.030)], (0.046 * side, -0.052, 0.172), LENS, 26, ("X", 84))
    lathe([(0.030, 0.0), (0.040, 0.010), (0.040, 0.048), (0.032, 0.054)], (0.062 * side, -0.052, 0.078), STEEL, 22, ("Y", 90 * side))
    lathe([(0.041, 0.016), (0.043, 0.022), (0.041, 0.028)], (0.062 * side, -0.052, 0.078), PURPLE, 22, ("Y", 90 * side))
    rod([(0.095 * side, 0.03, 0.19), (0.085 * side, 0.09, 0.205), (0, 0.115, 0.21)], 0.010, CLOTH, 8)
front([(0.052, 0.040), (0.048, 0.085), (0.036, 0.095)], (0, 0, 0.092), RUBBER, 24)
front([(0.032, 0.094), (0.032, 0.100), (0.020, 0.102)], (0, 0, 0.092), STEEL, 20)
export("tolerance")

# Comando: megafone
lathe([(0.034, -0.070), (0.038, -0.060), (0.044, 0.010), (0.062, 0.070), (0.104, 0.140), (0.108, 0.146), (0.098, 0.142),
       (0.052, 0.072), (0.030, 0.020)], (0, 0, 0.175), IVORY, 32, ("X", 82))
lathe([(0.029, 0.021), (0.018, 0.050), (0.006, 0.058)], (0, 0, 0.175), PURPLE, 20, ("X", 82))
rim = Matrix.Translation((0, 0, 0.175)) @ Matrix.Rotation(math.radians(82), 4, "X")
rod([rim @ Vector((0.107 * math.cos(a), 0.107 * math.sin(a), 0.143)) for a in [math.tau * i / 32 for i in range(33)]], 0.0075, PURPLE, 8)
lathe([(0.046, -0.120), (0.054, -0.112), (0.054, -0.072), (0.046, -0.064)], (0, 0, 0.175), RUBBER, 24, ("X", 82))
box((0.030, 0.042, 0.110), (0, 0.030, 0.075), RUBBER, 0.010, ("X", -8))
box((0.012, 0.016, 0.036), (0, -0.006, 0.105), CROSS, 0.004)
box((0.075, 0.095, 0.018), (0, 0.035, 0.009), RUBBER, 0.007)
export("command", Matrix.Rotation(math.radians(48), 4, "Z"))

# Formação: tabuleiro com a equipe em ponta de lança
tilt = 24
box((0.33, 0.27, 0.020), (0, 0.02, 0.075), IRON, 0.008, ("X", tilt))
box((0.30, 0.24, 0.006), (0, 0.016, 0.086), PURPLE, 0.002, ("X", tilt))
box((0.30, 0.03, 0.10), (0, 0.10, 0.05), IRON, 0.008)
slope = Matrix.Translation((0, 0.012, 0.090)) @ Matrix.Rotation(math.radians(tilt), 4, "X")
spots = [(0, -0.062), (-0.062, -0.002), (0.062, -0.002), (-0.112, 0.060), (0.112, 0.060)]
for i, (x, y) in enumerate(spots):
    at = slope @ Vector((x, y, 0))
    size = 1.25 if i == 0 else 1.0
    lathe([(0.024 * size, 0.0), (0.024 * size, 0.008), (0.013 * size, 0.018), (0.012 * size, 0.034)], at, CROSS if i == 0 else IVORY, 18)
    ball(0.020 * size, at + Vector((0, 0, 0.048 * size)), CROSS if i == 0 else IVORY, 18)
for a, b in ((0, 1), (0, 2), (1, 3), (2, 4)):
    ends = [slope @ Vector((spots[k][0], spots[k][1], 0.002)) for k in (a, b)]
    rod(ends, 0.0045, IVORY, 6)
export("formation")

# Moral: a bandeira da equipe
box((0.11, 0.11, 0.022), (-0.10, 0, 0.011), IRON, 0.008)
rod([(-0.10, 0, 0.015), (-0.10, 0, 0.350)], 0.0095, STEEL, 12)
ball(0.018, (-0.10, 0, 0.358), BRASS, 16)


def wave(u):
    return 0.024 * math.sin(u * 6.2) * max(u, 0.0) ** 0.5


mesh = bmesh.new()
STEPS = 14
sides = []
for face in (-1, 1):
    grid = []
    for i in range(STEPS + 1):
        u = i / STEPS
        sway = wave(u)
        grid.append([mesh.verts.new((-0.092 + 0.255 * u, sway + 0.004 * face, 0.335 - 0.170 * v - 0.018 * u))
                     for v in (0.0, 0.25, 0.5, 0.75, 1.0)])
    sides.append(grid)
for face, grid in enumerate(sides):
    for i in range(STEPS):
        for k in range(4):
            quad = (grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1])
            mesh.faces.new(quad if face else tuple(reversed(quad)))
for i in range(STEPS):
    for k in (0, 4):
        mesh.faces.new((sides[0][i][k], sides[0][i + 1][k], sides[1][i + 1][k], sides[1][i][k]))
for i in (0, STEPS):
    for k in range(4):
        mesh.faces.new((sides[0][i][k], sides[0][i][k + 1], sides[1][i][k + 1], sides[1][i][k]))
bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
add(mesh, CLOTH_PURPLE, True)
emblem = plate(star(0.062), 0.016, (0.030, 0, 0.246), IVORY, 0.002)
for v in emblem.data.vertices:
    v.co.y += wave((v.co.x + 0.092) / 0.255)
export("morale")

# Marcação: alvo com a mosca acesa
for i, (size, mat) in enumerate(((0.140, IVORY), (0.108, CROSS), (0.074, IVORY), (0.040, CROSS))):
    front([(size, 0.004 * i), (size, 0.012 + 0.004 * i)], (0, 0, 0.170), mat, 40)
front([(0.146, -0.010), (0.148, 0.0), (0.146, 0.008)], (0, 0, 0.170), IRON, 40)
front([(0.012, 0.024), (0.010, 0.030)], (0, 0, 0.170), DOT, 16)
for side in (-1, 1):
    rod([(0.07 * side, 0.015, 0.075), (0.10 * side, 0.050, 0.0)], 0.011, IRON, 8)
rod([(0, 0.02, 0.10), (0, 0.13, 0.0)], 0.011, IRON, 8)
# O dardo cravado
rod([(0.012, -0.030, 0.176), (0.060, -0.130, 0.215)], [0.004, 0.007], STEEL, 8)
rod([(0.060, -0.130, 0.215), (0.086, -0.185, 0.236)], [0.013, 0.010], PURPLE, 8)
export("mark")

# Longo alcance: a bala atravessa as chapas
for i, x in enumerate((-0.075, 0.015, 0.105)):
    outline = [(-0.062, 0.0), (0.062, 0.0), (0.062, 0.125), (0.034, 0.150), (0.030, 0.205), (-0.030, 0.205), (-0.034, 0.150), (-0.062, 0.125)]
    thing = plate(outline, 0.014, (0, 0, 0.012), CROSS if i == 2 else IVORY, 0.003)
    thing.data.transform(Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z"))
    ring(0.030, 0.006, (x - 0.008, 0, 0.100), BLACK, ("Z", 90), 20)
box((0.27, 0.15, 0.014), (0.01, 0, 0.007), IRON, 0.005)
rod([(-0.200, 0, 0.100), (0.110, 0, 0.100)], [0.003, 0.012], SPARK, 10)
lathe([(0.021, 0.0), (0.022, 0.006), (0.022, 0.050), (0.016, 0.078), (0.004, 0.100)], (0.110, 0, 0.100), BRASS, 18, ("Y", 90))
export("pierce", Matrix.Rotation(math.radians(180), 4, "Z"))

# Furtividade: capuz de ninja, só os olhos de fora
ball((0.098, 0.100, 0.118), (0, 0, 0.170), CLOTH, 32)
lathe([(0.112, 0.0), (0.116, 0.010), (0.100, 0.034), (0.066, 0.052), (0.062, 0.090)], (0, 0.008, 0), CLOTH, 28)
ball((0.079, 0.030, 0.026), (0, -0.080, 0.186), IVORY, 24)
for side in (-1, 1):
    ball((0.015, 0.008, 0.015), (0.032 * side, -0.107, 0.186), BLACK, 14)
    ball((0.006, 0.004, 0.006), (0.032 * side + 0.004, -0.114, 0.191), LENS, 8)
lathe([(0.0995, -0.012), (0.1020, 0.0), (0.0995, 0.012)], (0, 0.0, 0.232), PURPLE, 32)
for turn, z in ((0.9, 0.225), (0.45, 0.205)):
    rod([(-0.080, 0.060, 0.232), (-0.130, 0.062, z), (-0.172, 0.050, z - 0.060 * turn)], [0.013, 0.012, 0.004], PURPLE, 8)
export("stealth")

# Base: caixa de suprimento aberta, com kit, balas e o farol
box((0.29, 0.19, 0.115), (0, 0, 0.0575), OLIVE, 0.010)
for x in (-0.125, 0.125):
    box((0.022, 0.200, 0.122), (x, 0, 0.0585), IRON, 0.004)
box((0.27, 0.17, 0.006), (0, 0, 0.114), BLACK, 0.0)
box((0.29, 0.016, 0.175), (0, 0.120, 0.180), OLIVE, 0.007, ("X", -16))
box((0.110, 0.075, 0.070), (-0.066, -0.020, 0.140), IVORY, 0.012)
box((0.046, 0.006, 0.016), (-0.066, -0.059, 0.142), CROSS, 0.001)
box((0.016, 0.006, 0.046), (-0.066, -0.059, 0.142), CROSS, 0.001)
for i in range(4):
    bullet(0.012 + 0.030 * i, -0.030, 0.100, 1.25)
    bullet(0.012 + 0.030 * i, 0.022, 0.100, 1.25)
box((0.110, 0.004, 0.045), (0, -0.097, 0.055), PURPLE, 0.002)
export("base")

# Interferência: bloqueador de sinal, com as antenas
box((0.240, 0.110, 0.095), (0, 0, 0.0475), RUBBER, 0.014)
box((0.130, 0.006, 0.050), (-0.040, -0.056, 0.050), ICE, 0.002)
rod([(-0.095, -0.061, 0.050), (-0.070, -0.061, 0.050), (-0.058, -0.061, 0.066), (-0.040, -0.061, 0.034),
     (-0.022, -0.061, 0.066), (-0.010, -0.061, 0.050), (0.015, -0.061, 0.050)], 0.003, IVORY, 6)
front([(0.020, 0.052), (0.020, 0.064), (0.016, 0.068)], (0.075, 0, 0.050), CROSS, 18)
for i, high in enumerate((0.115, 0.165, 0.165, 0.115)):
    x = -0.090 + 0.060 * i
    lathe([(0.015, 0.092), (0.015, 0.108), (0.010, 0.112)], (x, 0.015, 0), STEEL, 14)
    rod([(x, 0.015, 0.105), (x, 0.015, 0.105 + high)], 0.0085, IRON, 10)
    ball(0.012, (x, 0.015, 0.108 + high), PURPLE, 12)
for k, size in enumerate((0.030, 0.052)):
    for side in (-1, 1):
        arc = [(side * (0.105 + size * math.cos(a)), 0.015, 0.262 + size * math.sin(a)) for a in (-0.9, -0.45, 0.0, 0.45, 0.9)]
        rod(arc, 0.0055, SPARK, 6)
export("jam")

# Reconhecimento: binóculo em cima do mapa
for i, x in enumerate((-0.128, -0.043, 0.043, 0.128)):
    box((0.090, 0.230, 0.005), (x, 0, 0.012), IVORY, 0.001, ("Y", 9 if i % 2 else -9))
rod([(-0.150, -0.090, 0.024), (-0.100, -0.095, 0.018), (-0.050, -0.070, 0.020), (0.0, -0.095, 0.024), (0.060, -0.085, 0.022)], 0.005, PURPLE, 6)
for turn in (45, -45):
    box((0.042, 0.010, 0.006), (0.118, -0.080, 0.020), CROSS, 0.001, ("Z", turn))
for side in (-1, 1):
    x = 0.047 * side
    lathe([(0.027, -0.105), (0.030, -0.100), (0.030, -0.070), (0.024, -0.066), (0.024, -0.030), (0.038, -0.020), (0.043, 0.070), (0.046, 0.074), (0.046, 0.092), (0.041, 0.095)],
          (x, 0.030, 0.095), RUBBER, 24, ("X", 72))
    lathe([(0.039, 0.094), (0.030, 0.098)], (x, 0.030, 0.095), LENS, 24, ("X", 72))
    lathe([(0.047, 0.076), (0.049, 0.083), (0.047, 0.090)], (x, 0.030, 0.095), STEEL, 24, ("X", 72))
box((0.060, 0.070, 0.026), (0, 0.045, 0.102), IRON, 0.008, ("X", -18))
lathe([(0.013, -0.02), (0.013, 0.02)], (0, 0.075, 0.122), STEEL, 14, ("X", 72))
export("recon")

# Linha de frente: escudo balístico
mesh = bmesh.new()
rows = []
for face in (0.0, 0.016):
    side = []
    for i in range(13):
        a = math.radians(-46 + 92 * i / 12)
        turn = Vector((math.sin(a), -math.cos(a), 0))
        side.append([mesh.verts.new(turn * (0.165 - face) + Vector((0, 0.140, z))) for z in (0.0, 0.33)])
    rows.append(side)
for i in range(12):
    mesh.faces.new((rows[0][i][0], rows[0][i + 1][0], rows[0][i + 1][1], rows[0][i][1]))
    mesh.faces.new((rows[1][i][1], rows[1][i + 1][1], rows[1][i + 1][0], rows[1][i][0]))
    for k in (0, 1):
        mesh.faces.new((rows[0][i][k], rows[0][i + 1][k], rows[1][i + 1][k], rows[1][i][k]))
for i in (0, 12):
    mesh.faces.new((rows[0][i][0], rows[0][i][1], rows[1][i][1], rows[1][i][0]))
bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
bmesh.ops.bevel(mesh, geom=[e for e in mesh.edges if e.calc_face_angle(0) > 0.9], offset=0.005, segments=2, affect="EDGES")
add(mesh, RUBBER, True).data.set_sharp_from_angle(angle=math.radians(35))


def on_shield(x_angle, z, size, mat, out=0.0):
    a = math.radians(x_angle)
    box(size, (math.sin(a) * (0.166 + out), 0.140 - math.cos(a) * (0.166 + out), z), mat, 0.003, ("Z", x_angle))


for a in (-15, 0, 15):
    on_shield(a, 0.262, (0.046, 0.008, 0.052), IRON)
    on_shield(a, 0.262, (0.045, 0.010, 0.036), LENS, 0.001)
for a in (-30, -15, 0, 15, 30):
    on_shield(a, 0.120, (0.046, 0.007, 0.050), IVORY)
    on_shield(a, 0.120, (0.046, 0.009, 0.012), PURPLE, 0.0005)
for a in (-40, 40):
    for z in (0.035, 0.295):
        on_shield(a, z, (0.014, 0.010, 0.014), STEEL)
export("front")

# Granada
lathe([(0.030, 0.0), (0.062, 0.012), (0.082, 0.050), (0.088, 0.095), (0.080, 0.145), (0.058, 0.180), (0.034, 0.194)], (0, 0, 0), OLIVE, 24)
for z, size in ((0.050, 0.0835), (0.095, 0.0895), (0.143, 0.0820)):
    lathe([(size - 0.004, -0.004), (size, 0.0), (size - 0.004, 0.004)], (0, 0, z), BLACK, 24)
for i in range(8):
    a = math.tau * (i + 0.5) / 8
    rod([(r * math.cos(a), r * math.sin(a), z) for r, z in ((0.063, 0.014), (0.083, 0.050), (0.089, 0.095), (0.081, 0.145), (0.060, 0.178))], 0.0035, BLACK, 6)
lathe([(0.036, 0.186), (0.036, 0.212), (0.028, 0.218), (0.028, 0.238), (0.020, 0.242)], (0, 0, 0), STEEL, 20)
rod([(-0.020, 0, 0.240), (0.040, 0, 0.246), (0.088, 0, 0.205), (0.108, 0, 0.120)], [0.010, 0.012, 0.012, 0.010], STEEL, 8)
ring(0.036, 0.006, (-0.066, -0.004, 0.222), CROSS, ("Z", 20), 24)
rod([(-0.030, 0, 0.226), (0.030, 0, 0.226)], 0.005, BRASS, 8)
export("grenade")

# Pressão: a bola de ferro que prende o inimigo
ball(0.098, (0.040, 0.02, 0.098), IRON, 32)
lathe([(0.030, 0.0), (0.030, 0.014), (0.022, 0.018)], (0.040, 0.02, 0.190), STEEL, 18)
links = [(0.022, -0.012, 0.214, 70), (-0.022, -0.030, 0.196, 0), (-0.062, -0.046, 0.150, 80), (-0.092, -0.060, 0.100, 10), (-0.112, -0.074, 0.050, 85)]
for x, y, z, turn in links:
    ring(0.017, 0.0068, (x, y, z), STEEL, ("Z", turn), 18, 1.6)
ring(0.046, 0.013, (-0.088, -0.115, 0.016), PURPLE, ("X", 90), 26)
box((0.026, 0.030, 0.030), (-0.106, -0.076, 0.018), STEEL, 0.006)
export("pressure")

# Cura: cruz de gelo, com a onda que alcança quem está em volta
lathe([(0.120, 0.0), (0.124, 0.006), (0.124, 0.020), (0.110, 0.026)], (0, 0, 0), RUBBER, 32)
for size in (0.098, 0.070):
    lathe([(size - 0.005, 0.024), (size, 0.030), (size - 0.005, 0.034)], (0, 0, 0), ICE, 32)
arm, long = 0.036, 0.105
cross = [(-arm, -long), (arm, -long), (arm, -arm), (long, -arm), (long, arm), (arm, arm), (arm, long), (-arm, long), (-arm, arm), (-long, arm), (-long, -arm), (-arm, -arm)]
plate([(x * 1.16, z * 1.16) for x, z in cross], 0.050, (0, 0.006, 0.180), IVORY, 0.012)
plate(cross, 0.070, (0, -0.002, 0.180), HEALING, 0.010)
rod([(0, 0.006, 0.020), (0, 0.006, 0.070)], 0.016, STEEL, 12)
export("heal")

# Reanimação: desfibrilador com as duas pás
box((0.250, 0.150, 0.125), (0, 0.035, 0.0625), CROSS, 0.018)
box((0.150, 0.008, 0.070), (-0.030, -0.042, 0.072), BLACK, 0.003)
rod([(-0.095, -0.048, 0.070), (-0.066, -0.048, 0.070), (-0.052, -0.048, 0.094), (-0.034, -0.048, 0.046), (-0.018, -0.048, 0.082), (-0.008, -0.048, 0.070), (0.034, -0.048, 0.070)], 0.004, ICE, 6)
front([(0.018, 0.0), (0.018, 0.012), (0.014, 0.015)], (0.082, -0.040, 0.085), IVORY, 18)
front([(0.011, 0.0), (0.011, 0.010)], (0.082, -0.040, 0.045), GAS, 14)
for side in (-1, 1):
    x = 0.068 * side
    box((0.092, 0.088, 0.018), (x, 0.030, 0.136), STEEL, 0.006)
    box((0.082, 0.078, 0.022), (x, 0.030, 0.152), IRON, 0.008)
    rod([(x, -0.004, 0.160), (x, -0.004, 0.196), (x, 0.064, 0.196), (x, 0.064, 0.160)], 0.013, IVORY, 10)
    coil = [(0.132 * side + 0.012 * side * math.cos(k * 1.3), -0.010 + 0.012 * k * 0.5, 0.150 - 0.018 * k * 0.5 + 0.010 * math.sin(k * 1.3)) for k in range(12)]
    rod(coil, 0.0055, RUBBER, 6)
export("revive")

# Química: frasco com o líquido roxo borbulhando
lathe([(0.100, 0.0), (0.112, 0.008), (0.110, 0.024), (0.066, 0.118), (0.058, 0.128)], (0, 0, 0), GAS, 32)
lathe([(0.0585, 0.126), (0.034, 0.182), (0.032, 0.232), (0.040, 0.236), (0.040, 0.248), (0.032, 0.250)], (0, 0, 0), GLASS, 28)
lathe([(0.030, 0.242), (0.034, 0.274), (0.030, 0.280)], (0, 0, 0), CORK, 20)
lathe([(0.1135, 0.0), (0.1150, 0.010), (0.1125, 0.018)], (0, 0, 0), GLASS, 32)
for x, y, z, size in ((-0.035, -0.092, 0.040, 0.013), (0.024, -0.088, 0.058, 0.009), (0.050, -0.080, 0.030, 0.011), (-0.010, -0.074, 0.088, 0.008)):
    ball(size, (x, y, z), IVORY, 12)
for x, z, size in ((0.075, 0.250, 0.020), (0.108, 0.292, 0.013), (0.070, 0.312, 0.009)):
    ball(size, (x, -0.02, z), LENS, 16)
export("chem")

# A troca de mercadoria: a caixa fechada
box((0.25, 0.22, 0.215), (0, 0, 0.1125), HONEY, 0.006)
for z in (0.018, 0.207):
    for y in (-0.112, 0.112):
        box((0.27, 0.016, 0.034), (0, y, z), CORK, 0.004)
    for x in (-0.127, 0.127):
        box((0.016, 0.240, 0.034), (x, 0, z), CORK, 0.004)
for x in (-0.122, 0.122):
    for y in (-0.110, 0.110):
        box((0.030, 0.022, 0.215), (x, y, 0.1125), CORK, 0.004)
curve = bpy.data.curves.new("duvida", "FONT")
curve.body = "?"
curve.size = 0.20
curve.extrude = 0.006
curve.bevel_depth = 0.0015
curve.align_x, curve.align_y = "CENTER", "CENTER"
text = bpy.data.objects.new("duvida", curve)
bpy.context.collection.objects.link(text)
bpy.context.view_layer.update()
shape = bpy.data.meshes.new_from_object(text)
bpy.data.objects.remove(text)
shape.transform(Matrix.Translation((0, -0.116, 0.112)) @ Matrix.Rotation(math.radians(90), 4, "X"))
shape.materials.clear()
shape.materials.append(IVORY)
mark = bpy.data.objects.new("parte", shape)
bpy.context.collection.objects.link(mark)
parts.append(mark)
export("restock")
