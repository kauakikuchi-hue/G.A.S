"""Ferramentas para fazer móveis só com código. Usado por moveis_base.py e moveis_bar.py.

Metros do jogo. A frente da peça é -y aqui (vira +z no jogo). O nome do material é o nome do arquivo
em levels/surface/bunker/: a importação troca um pelo outro (ver materiais.py).
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "levels", "base", "props")
VIEW = {
    "aco": (0.08, 0.08, 0.09), "aco_claro": (0.19, 0.19, 0.21), "aco_parede": (0.08, 0.08, 0.09),
    "aco_claro_parede": (0.19, 0.19, 0.21), "ferro_parede": (0.02, 0.02, 0.022),
    "ferro": (0.02, 0.02, 0.022), "chapa": (0.075, 0.08, 0.05), "concreto": (0.13, 0.13, 0.13),
    "madeira": (0.06, 0.035, 0.03), "madeira_clara": (0.18, 0.11, 0.07), "latao": (0.6, 0.38, 0.15),
    "couro": (0.15, 0.01, 0.015), "couro_preto": (0.02, 0.02, 0.025), "veludo": (0.2, 0.01, 0.015),
    "la": (0.1, 0.1, 0.1), "lencol": (0.5, 0.5, 0.48), "borracha": (0.015, 0.015, 0.018),
    "louca": (0.75, 0.75, 0.74), "pedra": (0.35, 0.34, 0.36), "papel": (0.6, 0.55, 0.45),
    "tinta_branca": (0.48, 0.47, 0.45), "preto": (0.006, 0.006, 0.008), "feltro": (0.12, 0.01, 0.02),
    "luz_quente": (1.0, 0.6, 0.25), "luz_fria": (0.7, 0.85, 1.0), "luz_vermelha": (1.0, 0.05, 0.08),
    "luz_roxa": (0.5, 0.2, 1.0), "tela": (0.9, 0.85, 0.7), "espelho": (0.5, 0.55, 0.6),
    "luz_abajur": (1.0, 0.3, 0.14), "luz_fundo": (1.0, 0.55, 0.2), "garrafa_ambar": (0.4, 0.16, 0.03),
    "garrafa_vinho": (0.2, 0.01, 0.03), "garrafa_roxa": (0.16, 0.05, 0.3), "garrafa_verde": (0.04, 0.12, 0.05),
    "garrafa_clara": (0.5, 0.52, 0.5), "lambri": (0.05, 0.03, 0.028),
    "persiana": (0.18, 0.18, 0.2), "cano": (0.15, 0.12, 0.1), "agua": (0.1, 0.12, 0.13),
}
ONLY = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
bpy.ops.wm.read_factory_settings(use_empty=True)
parts = []


def paint(name):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*VIEW[name], 1)
    return mat


def add(mesh, mat, smooth=False, sharp=40):
    data = bpy.data.meshes.new("parte")
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(paint(mat))
    for face in data.polygons:
        face.use_smooth = smooth
    if smooth:
        data.set_sharp_from_angle(angle=math.radians(sharp))
    obj = bpy.data.objects.new("parte", data)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def spun(mesh, at, turn):
    place = Matrix.Translation(at)
    for axis, degrees in turn or []:
        place = place @ Matrix.Rotation(math.radians(degrees), 4, axis)
    bmesh.ops.transform(mesh, matrix=place, verts=mesh.verts)


def box(size, at, mat, bevel=0.012, turn=None, seg=1, taper=1.0):
    """Caixa pelo centro. `taper` aperta o topo."""
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1.0, matrix=Matrix.Diagonal((*size, 1)))
    if taper != 1.0:
        for v in mesh.verts:
            if v.co.z > 0:
                v.co.x *= taper
                v.co.y *= taper
    if bevel:
        bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=min(bevel, min(size) * 0.45), segments=seg, profile=0.6,
                        affect="EDGES")
    spun(mesh, at, turn)
    return add(mesh, mat, seg > 1)


def soft(size, at, mat, round_=0.08, turn=None, puff=0.0):
    """Almofada: caixa bem arredondada, com a barriga um pouco cheia."""
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1.0, matrix=Matrix.Diagonal((*size, 1)))
    bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=min(round_, min(size) * 0.48), segments=3, profile=0.7,
                    affect="EDGES")
    if puff:
        bmesh.ops.subdivide_edges(mesh, edges=mesh.edges[:], cuts=1, use_grid_fill=True)
        for v in mesh.verts:
            k = max(0.0, 1 - (2 * v.co.x / size[0]) ** 2) * max(0.0, 1 - (2 * v.co.y / size[1]) ** 2)
            v.co.z += puff * k * (1 if v.co.z > 0 else -0.3)
    spun(mesh, at, turn)
    return add(mesh, mat, True, 60)


def lathe(profile, at, mat, sides=20, turn=None, open_=False):
    """Peça torneada: [(raio, altura)] de baixo para cima."""
    mesh = bmesh.new()
    rings = []
    for radius, z in profile:
        rings.append([mesh.verts.new((radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides),
                                      z)) for i in range(sides)])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.faces.new((low[i], low[j], high[j], high[i]))
    if not open_:
        mesh.faces.new(list(reversed(rings[0])))
        mesh.faces.new(rings[-1])
    spun(mesh, at, turn)
    return add(mesh, mat, True, 38)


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
                                                     + up * math.sin(math.tau * k / sides))) for k in range(sides)])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.faces.new((low[i], low[j], high[j], high[i]))
    mesh.faces.new(list(reversed(rings[0])))
    mesh.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    return add(mesh, mat, True, 50)


def bend(points, radius, mat, corner=0.08, sides=8, steps=5):
    """Tubo com as quinas arredondadas."""
    pts = [Vector(p) for p in points]
    path = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        r = min(corner, (b - a).length * 0.49, (c - b).length * 0.49)
        p, q = b + (a - b).normalized() * r, b + (c - b).normalized() * r
        for i in range(steps + 1):
            t = i / steps
            path.append(p.lerp(b, t).lerp(b.lerp(q, t), t))
    path.append(pts[-1])
    return rod(path, radius, mat, sides)


def plate(outline, thick, at, mat, bevel=0.0, turn=None):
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
    if bevel:
        rims = [e for e in mesh.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
        bmesh.ops.bevel(mesh, geom=rims, offset=bevel, segments=1, profile=0.6, affect="EDGES")
    spun(mesh, at, turn)
    return add(mesh, mat, False)


def sheet(size, at, mat, height, cells=(14, 18), thick=0.03):
    """Pano aberto: grade com a altura dada por `height(x, y)`, com bainha."""
    mesh = bmesh.new()
    nx, ny = cells
    top, low = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x, y = (i / nx - 0.5) * size[0], (j / ny - 0.5) * size[1]
            z = height(x, y)
            top.append(mesh.verts.new((x, y, z)))
            low.append(mesh.verts.new((x, y, z - thick)))
    k = nx + 1
    for j in range(ny):
        for i in range(nx):
            a = j * k + i
            mesh.faces.new((top[a], top[a + 1], top[a + k + 1], top[a + k]))
    rim = [i for i in range(nx + 1)] + [j * k + nx for j in range(1, ny + 1)]
    rim += [ny * k + i for i in range(nx - 1, -1, -1)] + [j * k for j in range(ny - 1, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        mesh.faces.new((top[b], top[a], low[a], low[b]))
    bmesh.ops.translate(mesh, vec=at, verts=mesh.verts)
    return add(mesh, mat, True, 60)


def ball(radius, at, mat, detail=2):
    mesh = bmesh.new()
    bmesh.ops.create_icosphere(mesh, subdivisions=detail, radius=radius)
    bmesh.ops.translate(mesh, vec=at, verts=mesh.verts)
    return add(mesh, mat, True, 180)


def bolts(spots, mat="ferro", size=0.018, facing="y"):
    for at in spots:
        lathe([(size, 0.0), (size * 0.8, size * 0.6)], at, mat, 6, [("X", 90)] if facing == "y" else None)


def export(name):
    """Junta tudo e grava. Com nomes depois de `--`, grava só essas peças."""
    if ONLY and name not in ONLY:
        for obj in parts:
            bpy.data.objects.remove(obj)
        parts.clear()
        return
    whole = parts[0]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = whole
    if len(parts) > 1:
        bpy.ops.object.join()
    whole.name = whole.data.name = name
    whole.data.calc_loop_triangles()
    print("PECA", name, len(whole.data.loop_triangles), [m.name for m in whole.data.materials])
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True)
    bpy.data.objects.remove(whole)
    parts.clear()
