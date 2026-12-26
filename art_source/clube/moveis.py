"""Móveis e instrumentos do clube, feitos só com código. Um .glb por peça em levels/lobby/props/.

Metros do jogo; a frente é -y no Blender aqui dentro das peças viradas para quem as usa.

    blender -b --factory-startup --python art_source/clube/moveis.py
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "levels", "lobby", "props")
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, rough=0.55, metal=0.0, glow=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Roughness"].default_value = rough
    node.inputs["Metallic"].default_value = metal
    if glow:
        node.inputs["Emission Color"].default_value = (*color, 1)
        node.inputs["Emission Strength"].default_value = glow
    return mat


WOOD = material("madeira", (0.026, 0.024, 0.029), 0.38)
DARK = material("madeira_escura", (0.012, 0.011, 0.013), 0.42)
HONEY = material("madeira_clara", (0.050, 0.046, 0.054), 0.34)
BRASS = material("latao", (0.46, 0.44, 0.49), 0.30, 0.70)
LEATHER = material("couro", (0.30, 0.014, 0.030), 0.45)
BLACK = material("preto", (0.014, 0.013, 0.015), 0.35)
IVORY = material("marfim", (0.70, 0.68, 0.72), 0.4)
SKIN = material("pele", (0.66, 0.64, 0.68), 0.6)
RED = material("bateria", (0.30, 0.014, 0.030), 0.28)
VELVET = material("veludo", (0.26, 0.012, 0.028), 0.95)
GLOW = material("lampada", (1.0, 0.80, 0.84), 0.5, 0.0, 2.4)
AMBER = material("bebida", (0.42, 0.012, 0.050), 0.1)
PAPER = material("papel", (0.72, 0.70, 0.74), 0.9)
GREY = material("armario", (0.115, 0.108, 0.125), 0.45, 0.3)
CHERRY = material("contrabaixo", (0.20, 0.014, 0.026), 0.30)
CHERRY_DARK = material("contrabaixo_tampo", (0.115, 0.009, 0.018), 0.26)
parts = []


def add(mesh, mat, smooth=False):
    data = bpy.data.meshes.new("parte")
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    for face in data.polygons:
        face.use_smooth = smooth
    obj = bpy.data.objects.new("parte", data)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def box(size, at, mat, bevel=0.015, turn=None):
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1.0, matrix=Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=bevel, segments=2, profile=0.6, affect="EDGES")
    place = Matrix.Translation(at)
    if turn:
        place = place @ Matrix.Rotation(math.radians(turn[1]), 4, turn[0])
    bmesh.ops.transform(mesh, matrix=place, verts=mesh.verts)
    return add(mesh, mat)


def lathe(profile, at, mat, sides=20, turn=None):
    """Peça torneada: [(raio, altura)] de baixo para cima."""
    mesh = bmesh.new()
    rings = []
    for radius, z in profile:
        rings.append([mesh.verts.new((radius * math.cos(math.tau * i / sides),
                                      radius * math.sin(math.tau * i / sides), z)) for i in range(sides)])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.faces.new((low[i], low[j], high[j], high[i]))
    mesh.faces.new(list(reversed(rings[0])))
    mesh.faces.new(rings[-1])
    place = Matrix.Translation(at)
    if turn:
        place = place @ Matrix.Rotation(math.radians(turn[1]), 4, turn[0])
    bmesh.ops.transform(mesh, matrix=place, verts=mesh.verts)
    obj = add(mesh, mat, True)
    for edge in obj.data.edges:
        a, b = (obj.data.vertices[v] for v in edge.vertices)
        edge.use_edge_sharp = False
    obj.data.set_sharp_from_angle(angle=math.radians(38))
    return obj


def rod(points, radius, mat, sides=8):
    """Tubo pelos pontos; `radius` pode ser uma lista."""
    points = [Vector(p) for p in points]
    radii = radius if isinstance(radius, list) else [radius] * len(points)
    mesh = bmesh.new()
    rings, up = [], Vector((0.0, 0.0, 1.0))
    for i, p in enumerate(points):
        way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        if abs(way.dot(up)) > 0.98:
            up = Vector((1.0, 0.0, 0.0))
        side = way.cross(up).normalized()
        up = side.cross(way).normalized()
        rings.append([mesh.verts.new(p + radii[i] * (side * math.cos(math.tau * k / sides)
                                                     + up * math.sin(math.tau * k / sides)))
                      for k in range(sides)])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.faces.new((low[i], low[j], high[j], high[i]))
    mesh.faces.new(list(reversed(rings[0])))
    mesh.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    return add(mesh, mat, True)


def plate(outline, thick, at, mat, bevel=0.02):
    """Contorno [(x, z)] com espessura em y."""
    mesh = bmesh.new()
    front = [mesh.verts.new((x, -thick / 2, z)) for x, z in outline]
    back = [mesh.verts.new((x, thick / 2, z)) for x, z in outline]
    mesh.faces.new(front)
    mesh.faces.new(list(reversed(back)))
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        mesh.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    rims = [e for e in mesh.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
    bmesh.ops.bevel(mesh, geom=rims, offset=bevel, segments=2, profile=0.6, affect="EDGES")
    bmesh.ops.translate(mesh, vec=at, verts=mesh.verts)
    obj = add(mesh, mat, True)
    obj.data.set_sharp_from_angle(angle=math.radians(40))
    return obj


def export(name, tilt=None):
    whole = parts[0]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = whole
    if len(parts) > 1:
        bpy.ops.object.join()
    whole.name = whole.data.name = name
    if tilt:
        whole.data.transform(tilt)
    whole.data.calc_loop_triangles()
    print("PECA", name, len(whole.data.loop_triangles))
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
                              use_selection=True)
    bpy.data.objects.remove(whole)
    parts.clear()


def stool(name, height):
    lathe([(0.17, 0.0), (0.18, 0.02), (0.05, 0.045), (0.03, 0.07)], (0, 0, 0), BRASS)
    lathe([(0.028, 0.05), (0.028, height - 0.05)], (0, 0, 0), BRASS, 10)
    ring = [(0.13 * math.cos(math.tau * i / 16), 0.13 * math.sin(math.tau * i / 16), height - 0.25)
            for i in range(17)]
    rod(ring, 0.011, BRASS, 6)
    lathe([(0.15, height - 0.06), (0.20, height - 0.05), (0.215, height - 0.025), (0.19, height)],
          (0, 0, 0), LEATHER)
    lathe([(0.205, height - 0.062), (0.218, height - 0.055), (0.205, height - 0.045)], (0, 0, 0), BRASS)
    export(name)


stool("stool", 0.36)
stool("bar_stool", 0.58)

# Mesa redonda com abajur
lathe([(0.27, 0.0), (0.28, 0.025), (0.09, 0.05), (0.05, 0.10), (0.045, 0.30), (0.08, 0.44), (0.30, 0.49)],
      (0, 0, 0), DARK)
lathe([(0.54, 0.49), (0.58, 0.50), (0.58, 0.525), (0.55, 0.54)], (0, 0, 0), WOOD, 32)
lathe([(0.585, 0.503), (0.592, 0.512), (0.585, 0.522)], (0, 0, 0), BRASS, 32)
lathe([(0.06, 0.54), (0.055, 0.56), (0.015, 0.575), (0.012, 0.66)], (0, 0, 0), BRASS, 14)
lathe([(0.115, 0.65), (0.07, 0.76), (0.0601, 0.765)], (0, 0, 0), GLOW, 16)
export("table")

# Piano de armário: quem toca fica em -y, olhando para +y
box((1.36, 0.36, 1.02), (0, 0.46, 0.51), DARK, 0.02)
box((1.42, 0.42, 0.045), (0, 0.46, 1.04), WOOD, 0.012)
box((1.36, 0.26, 0.06), (0, 0.22, 0.52), DARK, 0.012)
box((1.24, 0.16, 0.022), (0, 0.20, 0.563), IVORY, 0.004)
for i in range(1, 24):
    box((0.004, 0.158, 0.003), (-0.62 + 1.24 * i / 24, 0.20, 0.5755), BLACK, 0)
for i in range(24):
    if i % 7 not in (2, 6):
        box((0.026, 0.095, 0.022), (-0.62 + 1.24 * (i + 1) / 24, 0.235, 0.583), BLACK, 0.003)
for side in (-1, 1):
    box((0.05, 0.30, 0.10), (side * 0.655, 0.23, 0.58), DARK, 0.012)
    lathe([(0.035, 0.0), (0.022, 0.05), (0.03, 0.25), (0.045, 0.46), (0.04, 0.50)], (side * 0.62, 0.13, 0), DARK, 12)
box((0.62, 0.02, 0.26), (0, 0.262, 0.80), WOOD, 0.008, ("X", -12))
box((0.24, 0.006, 0.20), (-0.125, 0.244, 0.81), PAPER, 0, ("X", -12))
box((0.24, 0.006, 0.20), (0.125, 0.244, 0.81), PAPER, 0, ("X", -12))
for x in (-0.07, 0.0, 0.07):
    box((0.03, 0.10, 0.012), (x, 0.24, 0.05), BRASS, 0.004)
export("piano")

# Contrabaixo: tampo virado para quem olha, braço para cima
half = [(0.0, 0.0), (0.14, 0.01), (0.235, 0.07), (0.265, 0.18), (0.235, 0.29), (0.165, 0.36), (0.150, 0.42),
        (0.175, 0.50), (0.195, 0.57), (0.165, 0.65), (0.09, 0.70), (0.035, 0.735)]
outline = half + [(-x, z) for x, z in reversed(half) if x > 0]
plate(outline, 0.17, (0, 0, 0.10), CHERRY, 0.028)
plate([(x * 0.93, z * 0.95 + 0.017) for x, z in outline], 0.182, (0, 0, 0.10), CHERRY_DARK, 0.01)
for face in (-1, 1):
    pass
box((0.055, 0.035, 0.80), (0, 0.092, 0.93), BLACK, 0.008)
box((0.060, 0.045, 0.56), (0, 0.072, 1.08), DARK, 0.012)
box((0.12, 0.018, 0.06), (0, 0.115, 0.40), HONEY, 0.006)
box((0.07, 0.02, 0.20), (0, 0.105, 0.24), BLACK, 0.008)
box((0.075, 0.06, 0.17), (0, 0.07, 1.42), DARK, 0.014)
rod([(0, 0.07, 1.49), (0, 0.10, 1.55), (0, 0.075, 1.59), (0, 0.045, 1.56)], [0.035, 0.032, 0.03, 0.024], DARK, 8)
for k, x in enumerate((-0.02, -0.007, 0.007, 0.02)):
    rod([(x * 1.4, 0.118, 0.33), (x * 1.6, 0.132, 0.43), (x, 0.114, 1.36)], 0.0022, BRASS, 4)
    rod([(0, 0.07, 1.37 + 0.03 * k), ((-1) ** k * 0.085, 0.07, 1.37 + 0.03 * k)], 0.008, BRASS, 6)
for x in (-0.10, 0.10):
    rod([(x * 1.15, 0.093, 0.34), (x * 0.9, 0.094, 0.42), (x * 1.1, 0.093, 0.51)], 0.007, BLACK, 5)
rod([(0, 0, 0.0), (0, 0, 0.12)], 0.010, BRASS, 6)
export("bass")

# Saxofone: bocal em cima, campana para a frente
curve = [(0, 0.0, 0.62), (0, 0.055, 0.655), (0, 0.10, 0.63), (0, 0.115, 0.56), (0, 0.12, 0.40), (0, 0.125, 0.20),
         (0, 0.14, 0.09), (0, 0.19, 0.045), (0, 0.245, 0.08), (0, 0.265, 0.17), (0, 0.285, 0.28), (0, 0.32, 0.35)]
rod(curve, [0.010, 0.012, 0.014, 0.018, 0.024, 0.033, 0.040, 0.044, 0.047, 0.054, 0.068, 0.100], BRASS, 14)
rod([(0, -0.055, 0.60), (0, 0.004, 0.622)], [0.008, 0.013], BLACK, 8)
for i in range(6):
    lathe([(0.017, 0), (0.019, 0.006), (0.008, 0.010)], (0.0, 0.152 + 0.002 * i, 0.50 - 0.055 * i), BRASS, 10, ("X", -90))
rod([(0.03, 0.12, 0.54), (0.04, 0.13, 0.36), (0.045, 0.14, 0.16)], 0.004, BRASS, 5)
export("sax")

# Bateria: quem toca fica em -y
lathe([(0.27, 0), (0.285, 0.015), (0.285, 0.30), (0.27, 0.315)], (0.0, 0.58, 0.285), RED, 28, ("X", -90))
lathe([(0.262, 0.0), (0.262, 0.32)], (0.0, 0.5775, 0.285), SKIN, 28, ("X", -90))
for y in (0.60, 0.88):
    lathe([(0.289, -0.012), (0.293, 0.0), (0.289, 0.012)], (0, y, 0.285), BRASS, 28, ("X", -90))
for x, y, z, r, h in ((-0.17, 0.30, 0.44, 0.17, 0.11), (-0.20, 0.60, 0.60, 0.14, 0.15), (0.16, 0.62, 0.60, 0.15, 0.16),
                      (0.42, 0.40, 0.24, 0.19, 0.28)):
    lathe([(r - 0.01, 0), (r, 0.01), (r, h - 0.01), (r - 0.008, h)], (x, y, z), RED, 22)
    lathe([(r - 0.012, h - 0.004), (r - 0.012, h + 0.003)], (x, y, z), SKIN, 22)
    lathe([(r + 0.004, h - 0.016), (r + 0.007, h - 0.006), (r + 0.003, h + 0.005)], (x, y, z), BRASS, 22)
for x, y, z, r in ((0.40, 0.50, 0.80, 0.24), (-0.52, 0.42, 0.66, 0.19), (-0.42, 0.82, 0.92, 0.21)):
    lathe([(r, 0.0), (r * 0.4, 0.014), (0.035, 0.022), (0.02, 0.04)], (x, y, z), BRASS, 24)
    rod([(x, y, 0.05), (x, y, z + 0.05)], 0.010, BRASS, 6)
    for a in range(3):
        rod([(x, y, 0.16), (x + 0.15 * math.cos(a * 2.1), y + 0.15 * math.sin(a * 2.1), 0.0)], 0.008, BRASS, 5)
rod([(-0.17, 0.30, 0.0), (-0.17, 0.30, 0.45)], 0.012, BRASS, 6)
export("drums")

# Copo baixo, baqueta, charuto, pano
lathe([(0.030, 0.0), (0.036, 0.004), (0.041, 0.085), (0.039, 0.086)], (0, 0, -0.04), AMBER, 14)
lathe([(0.042, 0.058), (0.044, 0.060), (0.045, 0.098), (0.043, 0.099)], (0, 0, -0.04), IVORY, 14)
export("glass")
rod([(0, -0.05, 0), (0, 0.22, 0), (0, 0.25, 0)], [0.007, 0.006, 0.009], HONEY, 6)
export("stick")
rod([(0, -0.03, 0), (0, 0.075, 0)], 0.011, CHERRY_DARK, 8)
rod([(0, 0.075, 0), (0, 0.090, 0)], 0.0105, GLOW, 8)
export("cigar")

# Balcão, em módulos de 1 m ao longo de y; o cliente fica em +x
box((0.62, 1.0, 0.80), (0, 0, 0.42), DARK, 0.0)
box((0.03, 0.80, 0.52), (0.315, 0, 0.46), WOOD, 0.012)
box((0.035, 0.62, 0.36), (0.325, 0, 0.46), HONEY, 0.012)
box((0.70, 1.0, 0.06), (0.0, 0, 0.03), BLACK, 0.0)
box((0.86, 1.0, 0.055), (0.03, 0, 0.845), HONEY, 0.0)
box((0.02, 1.0, 0.03), (0.465, 0, 0.845), BRASS, 0.0)
rod([(0.42, -0.5, 0.17), (0.42, 0.5, 0.17)], 0.018, BRASS, 8)
rod([(0.32, 0, 0.17), (0.42, 0, 0.17)], 0.012, BRASS, 6)
export("counter")

# Cortina com dobras, 7,6 m de largura
mesh = bmesh.new()
rows = []
for z, deep in ((0.0, 0.085), (0.7, 0.07), (1.7, 0.055), (2.6, 0.045)):
    row = []
    for i in range(221):
        x = -3.8 + 7.6 * i / 220
        row.append(mesh.verts.new((x + 0.015 * math.sin(3 * x + z), -deep * (math.sin(x * 15) + 0.35 * math.sin(x * 37 + z)), z)))
    rows.append(row)
for low, high in zip(rows, rows[1:]):
    for i in range(220):
        mesh.faces.new((low[i], low[i + 1], high[i + 1], high[i]))
add(mesh, VELVET, True)
for i in range(8):
    a, b = -3.8 + 0.95 * i, -2.85 + 0.95 * i
    drop = [(a + (b - a) * k / 10, 2.62 - 0.05 - 0.26 * math.sin(math.pi * k / 10)) for k in range(11)]
    plate([(b, 2.72), (a, 2.72)] + drop, 0.06, (0, -0.15, 0), VELVET, 0.012)
    rod([(x, -0.19, z) for x, z in drop], 0.014, BRASS, 5)
export("curtain")

# Armário de vestiário
box((0.64, 0.50, 1.86), (0, 0, 0.95), GREY, 0.02)
box((0.54, 0.02, 1.70), (0, -0.255, 0.97), GREY, 0.01)
for i in range(4):
    box((0.30, 0.012, 0.016), (0, -0.268, 1.55 + 0.05 * i), BLACK, 0)
box((0.03, 0.03, 0.14), (0.20, -0.275, 0.95), BRASS, 0.008)
box((0.20, 0.012, 0.09), (0, -0.268, 1.38), PAPER, 0.002)
export("locker")

# Lambri: painel de 1 m de largura para a parede
box((1.0, 0.05, 0.92), (0, 0, 0.46), WOOD, 0.0)
box((0.80, 0.03, 0.62), (0, -0.03, 0.47), DARK, 0.012)
box((0.66, 0.03, 0.48), (0, -0.042, 0.47), WOOD, 0.015)
box((1.0, 0.09, 0.05), (0, -0.015, 0.945), HONEY, 0.0)
box((1.0, 0.08, 0.10), (0, -0.015, 0.05), DARK, 0.0)
export("panel")

# Arandela
box((0.09, 0.03, 0.20), (0, 0.0, 0.0), BRASS, 0.01)
rod([(0, -0.01, -0.03), (0, -0.10, -0.05), (0, -0.13, 0.0)], 0.010, BRASS, 6)
lathe([(0.045, 0.0), (0.085, 0.14), (0.083, 0.141)], (0, -0.13, 0.0), GLOW, 14)
export("sconce")


# Estante do barman: 3,4 m de largura, encostada nas costas dele; a frente olha para -y.
box((3.4, 0.46, 0.10), (0, 0.0, 0.05), BLACK, 0.01)
box((3.4, 0.42, 0.74), (0, 0.02, 0.46), DARK, 0.012)
for i in range(5):
    x = -1.32 + 0.66 * i
    box((0.58, 0.03, 0.58), (x, -0.20, 0.46), WOOD, 0.012)
    box((0.42, 0.03, 0.42), (x, -0.215, 0.46), HONEY, 0.014)
    lathe([(0.010, 0), (0.020, 0.012), (0.012, 0.028)], (x + 0.20, -0.225, 0.66), BRASS, 10, ("X", 90))
box((3.5, 0.50, 0.05), (0, 0.0, 0.855), HONEY, 0.012)
box((3.4, 0.04, 1.52), (0, 0.21, 1.64), DARK, 0.0)
for i in range(3):
    box((1.02, 0.02, 1.34), (-1.09 + 1.09 * i, 0.185, 1.62), WOOD, 0.01)
for x in (-1.66, -0.545, 0.545, 1.66):
    box((0.09, 0.30, 1.50), (x, 0.06, 1.63), WOOD, 0.012)
    box((0.05, 0.02, 1.36), (x, -0.095, 1.62), HONEY, 0.006)
    box((0.12, 0.34, 0.07), (x, 0.06, 0.915), DARK, 0.012)
for z in (1.30, 1.80):
    box((3.24, 0.28, 0.045), (0, 0.07, z), HONEY, 0.008)
    box((3.24, 0.012, 0.022), (0, -0.075, z + 0.045), BRASS, 0.0)
box((3.56, 0.44, 0.07), (0, 0.02, 2.41), WOOD, 0.012)
box((3.66, 0.52, 0.06), (0, 0.0, 2.475), HONEY, 0.016)
box((3.50, 0.012, 0.03), (0, -0.206, 2.41), BRASS, 0.0)
for x in (-1.105, 0.0, 1.105):
    lathe([(0.030, 0.0), (0.062, -0.05), (0.060, -0.052)][::-1], (x, -0.10, 2.375), GLOW, 12)
export("back_bar")
