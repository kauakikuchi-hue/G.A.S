"""Ossos e órgãos da kill cam, feitos só com código. Um .glb com uma peça por nó.

A frente é -y no Blender, que vira +z no jogo. A cor dos vértices guarda a sombra dos vãos.

    blender -b --factory-startup --python art_source/ossos/ossos.py
"""

import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

OUT = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "..", "ui", "kill_cam", "gore", "ossos.glb"
)
RAYS = 40
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(4)


def blob(at, size, turn=(0, 0, 0)):
    mesh = bpy.data.meshes.new("blob")
    work = bmesh.new()
    bmesh.ops.create_uvsphere(work, u_segments=24, v_segments=16, radius=1.0)
    place = Matrix.LocRotScale(Vector(at), __import__("mathutils").Euler(turn), Vector(size))
    bmesh.ops.transform(work, matrix=place, verts=work.verts)
    work.to_mesh(mesh)
    work.free()
    return link(mesh)


def box(at, size, turn=(0, 0, 0)):
    mesh = bpy.data.meshes.new("box")
    work = bmesh.new()
    bmesh.ops.create_cube(work, size=1.0)
    place = Matrix.LocRotScale(Vector(at), __import__("mathutils").Euler(turn), Vector(size))
    bmesh.ops.transform(work, matrix=place, verts=work.verts)
    work.to_mesh(mesh)
    work.free()
    return link(mesh)


def tube(points, radii, sides=8, flat=1.0):
    """Cano por uma lista de pontos; `flat` achata a espessura."""
    mesh = bpy.data.meshes.new("tube")
    work = bmesh.new()
    rings = []
    for i, point in enumerate(points):
        ahead = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
        ahead.normalize()
        side = ahead.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
        up = side.cross(ahead)
        ring = []
        for k in range(sides):
            a = math.tau * k / sides
            ring.append(
                work.verts.new(
                    point + (side * math.cos(a) * flat + up * math.sin(a)) * radii[i]
                )
            )
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            work.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    work.faces.new(rings[0])
    work.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    return link(mesh)


def link(mesh):
    node = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(node)
    return node


def join(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    parts[0].name = name
    return parts[0]


def apply(node, kind, **values):
    bpy.context.view_layer.objects.active = node
    mod = node.modifiers.new(kind, kind)
    for key, value in values.items():
        setattr(mod, key, value)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def melt(node, voxel, smooth=6):
    """Funde as peças numa pele só."""
    apply(node, "REMESH", mode="VOXEL", voxel_size=voxel)
    apply(node, "SMOOTH", factor=0.5, iterations=smooth)


def thin(node, faces):
    count = sum(len(p.vertices) - 2 for p in node.data.polygons)
    if count > faces:
        apply(node, "DECIMATE", ratio=faces / count)


def carve(node, holes):
    for hole in holes:
        bpy.context.view_layer.objects.active = node
        mod = node.modifiers.new("cut", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = hole
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(hole)


def shade(node, reach):
    """Escurece os vãos: cada vértice olha em volta e conta o que está coberto."""
    work = bmesh.new()
    work.from_mesh(node.data)
    tree = BVHTree.FromBMesh(work)
    work.normal_update()
    light = []
    for vert in work.verts:
        open_sky = 0
        for i in range(RAYS):
            z = 1.0 - 2.0 * (i + 0.5) / RAYS
            a = i * 2.39996
            r = math.sqrt(1.0 - z * z)
            way = Vector((r * math.cos(a), r * math.sin(a), z))
            if way.dot(vert.normal) < 0.0:
                way = -way
            if tree.ray_cast(vert.co + vert.normal * 0.002 + way * 0.002, way, reach)[0] is None:
                open_sky += 1
        light.append(open_sky / RAYS)
    work.free()
    paint = node.data.color_attributes.new("Color", "BYTE_COLOR", "POINT")
    for i, value in enumerate(light):
        value = value**1.4
        paint.data[i].color = (value, value, value, 1.0)
    node.data.color_attributes.active_color = paint
    for polygon in node.data.polygons:
        polygon.use_smooth = True


def skull():
    face = join(
        [
            blob((0, 0.03, 0.045), (0.19, 0.205, 0.175)),
            blob((0, -0.095, -0.05), (0.135, 0.1, 0.1)),
            blob((0.105, -0.125, -0.075), (0.05, 0.05, 0.034)),
            blob((-0.105, -0.125, -0.075), (0.05, 0.05, 0.034)),
            blob((0.066, -0.165, 0.012), (0.066, 0.03, 0.022), (0, 0.12, 0)),
            blob((-0.066, -0.165, 0.012), (0.066, 0.03, 0.022), (0, -0.12, 0)),
            blob((0, -0.14, -0.125), (0.082, 0.062, 0.045)),
        ],
        "cranio",
    )
    melt(face, 0.011, 5)
    carve(
        face,
        [
            blob((0.066, -0.215, -0.04), (0.049, 0.085, 0.046), (0, 0.15, 0)),
            blob((-0.066, -0.215, -0.04), (0.049, 0.085, 0.046), (0, -0.15, 0)),
            blob((0.012, -0.21, -0.096), (0.013, 0.05, 0.026), (0, 0.25, 0)),
            blob((-0.012, -0.21, -0.096), (0.013, 0.05, 0.026), (0, -0.25, 0)),
        ],
    )
    thin(face, 1500)
    jaw_line = []
    for i in range(13):
        a = math.pi * (i / 12.0)
        jaw_line.append(
            Vector(
                (0.108 * math.cos(a), 0.0 - 0.19 * math.sin(a), -0.235 + 0.09 * abs(math.cos(a)) ** 5)
            )
        )
    jaw = tube(jaw_line, [0.026 + 0.006 * math.sin(math.pi * i / 12.0) for i in range(13)], 8, 0.7)
    parts = [face, jaw]
    for i in range(6):
        a = (i - 2.5) * 0.3
        at = (0.075 * math.sin(a) * 1.05, -0.085 - 0.105 * math.cos(a), -0.172)
        parts.append(box(at, (0.02, 0.016, 0.036), (0, 0, a)))
        at = (0.08 * math.sin(a) * 1.05, -0.075 - 0.108 * math.cos(a), -0.212)
        parts.append(box(at, (0.019, 0.015, 0.03), (0, 0, a)))
    whole = join(parts, "cranio")
    shade(whole, 0.16)


def spine(count, top, name=None):
    parts = []
    for i in range(count):
        z = top - 0.056 * i
        y = 0.012 * math.sin(i * 0.8)
        parts.append(blob((0, y, z), (0.036, 0.032, 0.024)))
        parts.append(blob((0, y + 0.042, z - 0.012), (0.011, 0.034, 0.013), (-0.5, 0, 0)))
        parts.append(blob((0.036, y + 0.014, z), (0.026, 0.011, 0.011), (0, 0.2, 0.4)))
        parts.append(blob((-0.036, y + 0.014, z), (0.026, 0.011, 0.011), (0, -0.2, -0.4)))
    node = join(parts, name or "coluna")
    apply(node, "DECIMATE", ratio=0.16)
    return node


def ribs():
    parts = [spine(7, 0.17)]
    parts[0].location.y = 0.1
    for i in range(6):
        z = 0.155 - 0.056 * i
        wide = [0.095, 0.135, 0.155, 0.162, 0.158, 0.14][i]
        deep = [0.085, 0.105, 0.118, 0.12, 0.112, 0.095][i]
        reach = 1.0 if i < 5 else 0.66
        for side in (-1, 1):
            line = []
            for k in range(13):
                t = k / 12.0 * reach
                a = math.pi * (0.5 - 0.99 * t)
                line.append(
                    Vector(
                        (
                            side * wide * max(math.cos(a), 0.0) ** 0.75 + side * 0.012,
                            deep * math.sin(a),
                            z - 0.075 * math.sin(t * math.pi * 0.62) + 0.03 * t * t,
                        )
                    )
                )
            thick = [0.0125 + 0.003 * math.sin(math.pi * k / 12.0) for k in range(13)]
            parts.append(tube(line, thick, 6))
    parts.append(blob((0, -0.112, 0.045), (0.026, 0.013, 0.105)))
    shade(join(parts, "costelas"), 0.12)


def femur():
    shaft = tube(
        [Vector((0.006 * math.sin(i * 0.8), 0, -0.17 + 0.034 * i)) for i in range(11)],
        [0.036 - 0.011 * math.sin(math.pi * i / 10.0) for i in range(11)],
        12,
    )
    parts = [shaft]
    for end in (-1, 1):
        parts.append(blob((0.036, 0, 0.185 * end), (0.043, 0.04, 0.043)))
        parts.append(blob((-0.036, 0, 0.18 * end), (0.04, 0.038, 0.04)))
    node = join(parts, "femur")
    melt(node, 0.01, 4)
    thin(node, 620)
    shade(node, 0.08)


def heart():
    node = join(
        [
            blob((0.035, 0, 0.02), (0.062, 0.05, 0.062)),
            blob((-0.035, 0, 0.022), (0.056, 0.048, 0.058)),
            blob((0.004, 0, -0.04), (0.052, 0.044, 0.062)),
            blob((0.012, 0, -0.085), (0.026, 0.026, 0.03)),
            tube([Vector((0.012, 0, 0.05)), Vector((0.018, 0, 0.1)), Vector((0.05, 0, 0.128))], [0.024, 0.023, 0.021], 10),
            tube([Vector((-0.03, 0.01, 0.05)), Vector((-0.036, 0.01, 0.1)), Vector((-0.05, 0.01, 0.13))], [0.018, 0.017, 0.016], 10),
        ],
        "coracao",
    )
    melt(node, 0.009, 3)
    thin(node, 900)
    shade(node, 0.06)


def meat():
    node = blob((0, 0, 0), (0.075, 0.06, 0.055))
    node.name = "carne"
    for vert in node.data.vertices:
        push = noise.noise(vert.co * 26.0) * 0.022 + noise.noise(vert.co * 60.0) * 0.008
        vert.co += vert.co.normalized() * push
    thin(node, 500)
    shade(node, 0.05)


skull()
backbone = spine(5, 0.11)
shade(backbone, 0.06)
ribs()
femur()
heart()
meat()
for node in bpy.data.objects:
    bpy.context.view_layer.objects.active = node
    node.select_set(True)
    print(node.name, len(node.data.vertices), sum(len(p.vertices) - 2 for p in node.data.polygons))
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
bpy.ops.export_scene.gltf(
    filepath=os.path.abspath(OUT),
    export_format="GLB",
    export_vertex_color="ACTIVE",
    export_materials="NONE",
    export_animations=False,
)
