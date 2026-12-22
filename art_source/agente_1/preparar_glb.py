"""agente_1.glb (bruto da Tripo) -> agente_1_godot.glb: sem meshopt, virado para +Z, lentes novas.

    blender -b --factory-startup --python art_source/agente_1/preparar_glb.py
"""

import math
import os

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
LENS_X, LENS_Z, LENS_R = 0.0715, 0.714, 0.0495
DOME, SEGMENTS, RINGS = 0.011, 20, 3

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "agente_1.glb"))
body = next(o for o in bpy.data.objects if o.type == "MESH")
world = body.matrix_world.copy()
body.parent = None
body.matrix_world = Matrix.Rotation(math.radians(-90), 4, "Z") @ world
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

glass = bpy.data.materials.new("lente")
glass.use_backface_culling = True
bsdf = glass.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = (0.004, 0.004, 0.005, 1)
bsdf.inputs["Roughness"].default_value = 0.18

tree = BVHTree.FromPolygons(
    [v.co for v in body.data.vertices], [p.vertices[:] for p in body.data.polygons]
)
for side in (-1, 1):
    cx = side * LENS_X
    # Plano da lente original, medido com raios vindos da frente.
    rows, depth = [], []
    for ring in (0.0, 0.02, 0.035, 0.044):
        for k in range(16):
            a = math.tau * k / 16
            dx, dz = ring * math.cos(a), ring * math.sin(a)
            hit = tree.ray_cast(Vector((cx + dx, -1, LENS_Z + dz)), Vector((0, 1, 0)))[0]
            rows.append((1, dx, dz))
            depth.append(hit.y)
    y0, sx, sz = np.linalg.lstsq(np.array(rows), np.array(depth), rcond=None)[0]
    normal = Vector((sx, -1, sz)).normalized()

    def point(frac, k):
        a = math.tau * k / SEGMENTS
        dx, dz = LENS_R * frac * math.cos(a), LENS_R * frac * math.sin(a)
        return Vector((cx + dx, y0 + sx * dx + sz * dz, LENS_Z + dz)) + normal * (
            DOME * (1 - frac * frac)
        )

    verts = [point(0, 0)]
    faces = [(0, 1 + k, 1 + (k + 1) % SEGMENTS) for k in range(SEGMENTS)]
    for r in range(1, RINGS + 1):
        verts += [point(r / RINGS, k) for k in range(SEGMENTS)]
    for r in range(RINGS - 1):
        for k in range(SEGMENTS):
            a, b = 1 + r * SEGMENTS + k, 1 + r * SEGMENTS + (k + 1) % SEGMENTS
            faces.append((a, a + SEGMENTS, b + SEGMENTS, b))
    mesh = bpy.data.meshes.new("lente")
    mesh.from_pydata(verts, [], faces)
    mesh.uv_layers.new(name=body.data.uv_layers[0].name)
    mesh.materials.append(glass)
    mesh.shade_smooth()
    print("LENTE", side, "normal da face", mesh.polygons[0].normal[:], "plano", normal[:])
    lens = bpy.data.objects.new("lente", mesh)
    bpy.context.collection.objects.link(lens)
    lens.select_set(True)

bpy.ops.object.join()
body.name = body.data.name = "agente_1"
body.data.calc_loop_triangles()
print("TRIS", len(body.data.loop_triangles), "MATERIAIS", len(body.data.materials))
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "agente_1_godot.glb"),
    export_format="GLB",
    use_selection=True,
    export_animations=False,
)
