"""Letras da tinta do chão: uma malha por caractere, com o desenho da fonte do jogo, em
levels/bunker/pieces/letras.glb. O TextMesh do Godot não fecha esta fonte porque os traços dela se
cruzam; aqui o cruzamento é resolvido uma vez só.

    blender -b --factory-startup --python art_source/bunker/letras.py

Cada malha se chama "u" mais o código do caractere ("u0041" é o A). O corpo da fonte mede 1 metro,
como em Font.get_string_size; a letra fica deitada no chão, com o alto dela para -z.
"""

import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montar import ROOT, oficina  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.geometry import delaunay_2d_cdt, interpolate_bezier  # noqa: E402

FONT = os.path.join(ROOT, "ui", "style", "gas_heavy.ttf")
CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZÀÁÂÃÇÉÊÍÓÔÕÚ0123456789"
STEPS = 7


def body_size():
    """O Blender encolhe a fonte pela altura total dela: isto desfaz."""
    with open(FONT, "rb") as file:
        raw = file.read()
    for i in range(struct.unpack_from(">H", raw, 4)[0]):
        name, _, start, _ = struct.unpack_from(">4sIII", raw, 12 + i * 16)
        if name == b"head":
            units, = struct.unpack_from(">H", raw, start + 18)
            low, = struct.unpack_from(">h", raw, start + 38)
            high, = struct.unpack_from(">h", raw, start + 42)
            return (high - low) / units
    raise ValueError("fonte sem tabela head")


def outlines(char):
    """Contornos da letra em linhas retas."""
    data = bpy.data.curves.new("letra", "FONT")
    data.font = bpy.data.fonts.load(FONT, check_existing=True)
    data.body = char
    obj = bpy.data.objects.new("letra", data)
    bpy.context.collection.objects.link(obj)
    curve = obj.to_curve(bpy.context.evaluated_depsgraph_get())
    found = []
    for spline in curve.splines:
        points = spline.bezier_points
        line = []
        for i, a in enumerate(points):
            b = points[(i + 1) % len(points)]
            straight = (a.handle_right - a.co).cross(b.co - a.co).length < 1e-6 \
                and (b.handle_left - b.co).cross(a.co - b.co).length < 1e-6
            steps = 2 if straight else STEPS
            line += [p.to_2d() for p in interpolate_bezier(a.co, a.handle_right, b.handle_left, b.co, steps)[:-1]]
        clean = [p for i, p in enumerate(line) if (p - line[i - 1]).length > 1e-5]
        if len(clean) > 2:
            found.append(clean)
    obj.to_curve_clear()
    bpy.data.objects.remove(obj)
    return found


def area(line):
    return sum(line[i - 1].cross(p) for i, p in enumerate(line)) / 2


def fill(lines):
    """Triângulos do que está dentro, contando as voltas: traço cruzado soma, miolo desconta."""
    verts, faces, turns = [], [], []
    for line in lines:
        turns.append(1 if area(line) > 0 else -1)
        first = len(verts)
        verts += line
        ring = list(range(first, len(verts)))
        faces.append(ring if turns[-1] > 0 else ring[::-1])
    out = delaunay_2d_cdt(verts, [], faces, 1, 1e-6)
    kept = [face for face, inside in zip(out[2], out[5]) if sum(turns[i] for i in inside) != 0]
    return out[0], kept


made = []
SCALE = body_size()
for char in CHARS:
    verts, faces = fill(outlines(char))
    mesh = bpy.data.meshes.new("u%04x" % ord(char))
    # Deitada: Blender (x, y, 0) vira jogo (x, 0, -y).
    mesh.from_pydata([Vector((v.x, v.y, 0.0)) * SCALE for v in verts], [], faces)
    mesh.validate()
    up = sum(p.normal.z for p in mesh.polygons)
    if up < 0:
        mesh.flip_normals()
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    made.append(obj)
    print("LETRA", char, len(faces), "%.3f" % max(v.co.x for v in mesh.vertices))

bpy.ops.object.select_all(action="DESELECT")
for obj in made:
    obj.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(oficina.OUT, "letras.glb"), export_format="GLB", use_selection=True, export_yup=True,
    export_apply=True, export_animations=False, export_materials="NONE", export_texcoords=False)
