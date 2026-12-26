"""Peças simples (caixas, tubos, perfis) para armas e equipamento feitos só com código.

Eixos: y = frente, z = cima. Unidade: 1 = altura do agente, quase.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    return mat


STEEL = material("aco", (0.034, 0.036, 0.041), 0.2, 0.36)
POLYMER = material("polimero", (0.012, 0.0125, 0.014), 0.0, 0.62)
HOLE = material("furo", (0.004, 0.004, 0.004), 0.0, 1.0)
GLASS = material("lente", (0.010, 0.013, 0.018), 0.0, 0.08)
parts = []


def solid(outline, width, mat, bevel=0.0012, side=0.0):
    """Perfil lateral [(frente, cima)] esticado para os dois lados."""
    mesh = bmesh.new()
    left = [mesh.verts.new((side - width / 2, y, z)) for y, z in outline]
    right = [mesh.verts.new((side + width / 2, y, z)) for y, z in outline]
    mesh.faces.new(left)
    mesh.faces.new(reversed(right))
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        mesh.faces.new((left[j], left[i], right[i], right[j]))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    if bevel:
        bmesh.ops.bevel(
            mesh, geom=mesh.edges[:], offset=bevel, segments=1, profile=0.5, affect="EDGES"
        )
    return add(mesh, mat)


def box(y0, y1, z0, z1, width, mat, bevel=0.0012, side=0.0):
    return solid([(y0, z0), (y1, z0), (y1, z1), (y0, z1)], width, mat, bevel, side)


def tube(y0, y1, z, radius, mat, sides=12, end=None):
    """Cilindro deitado; com `end`, vira cone e termina nesse raio, na frente."""
    mesh = bmesh.new()
    spin = Matrix.Translation((0, (y0 + y1) / 2, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    bmesh.ops.create_cone(
        mesh, cap_ends=True, segments=sides, radius1=radius, radius2=end or radius, depth=y1 - y0,
        matrix=spin,
    )
    return add(mesh, mat)


def add(mesh, mat):
    data = bpy.data.meshes.new("parte")
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    obj = bpy.data.objects.new("parte", data)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def rod(points, radius, mat, sides=8):
    """Tubo que passa pelos pontos (alça, fio, antena)."""
    curve = bpy.data.curves.new("fio", "CURVE")
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution = "3D", radius, (sides - 4) // 2
    curve.use_fill_caps = True
    line = curve.splines.new("POLY")
    line.points.add(len(points) - 1)
    for spot, point in zip(line.points, points):
        spot.co = (*point, 1)
    obj = bpy.data.objects.new("fio", curve)
    bpy.context.collection.objects.link(obj)
    mesh = bpy.data.meshes.new_from_object(obj)
    bpy.data.objects.remove(obj)
    mesh.materials.clear()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new("parte", mesh)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def export(path, name, scale=1.0):
    for obj in bpy.context.collection.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    whole = parts[0]
    whole.name = whole.data.name = name
    whole.data.transform(Matrix.Scale(scale, 4))
    whole.data.calc_loop_triangles()
    print("PECA", name, len(whole.data.loop_triangles), "triangulos")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    return whole
