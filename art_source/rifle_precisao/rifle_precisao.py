"""Rifle de precisão do agente 2, feito só com código -> rifle_precisao.glb e ficha.png.

    blender -b --factory-startup --python art_source/rifle_precisao/rifle_precisao.py

Eixos: y = frente, z = cima. A origem fica no meio do punho, onde a mão fecha.
Medidas em unidades do modelo do agente (1 = altura dele, quase).
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))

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


# Cano com ranhura e freio de boca.
tube(0.215, 0.350, 0.034, 0.0085, STEEL, 10)
tube(0.345, 0.400, 0.034, 0.0135, STEEL, 10)
tube(0.396, 0.4006, 0.034, 0.0070, HOLE, 10)
for y in (0.356, 0.374):
    box(y, y + 0.008, 0.030, 0.038, 0.0276, HOLE, 0)
# Caixa da culatra, janela de ejeção e alavanca do ferrolho, à direita.
solid(
    [(-0.040, 0.010), (0.095, 0.010), (0.095, 0.046), (-0.030, 0.046), (-0.040, 0.038)],
    0.0300, STEEL, 0.0022,
)
box(0.020, 0.062, 0.028, 0.043, 0.0020, HOLE, 0, 0.0148)
solid([(-0.006, 0.028), (0.004, 0.028), (0.000, 0.012), (-0.009, 0.012)], 0.0060, STEEL, 0.0010, 0.0190)
box(-0.013, 0.003, 0.002, 0.016, 0.0130, POLYMER, 0.0035, 0.0230)
# Guarda-mão grosso, com vãos fundos dos lados e trilho em cima.
solid(
    [(0.090, 0.008), (0.225, 0.014), (0.240, 0.022), (0.240, 0.046), (0.090, 0.046)],
    0.0340, POLYMER, 0.0030,
)
for y in (0.112, 0.146, 0.180):
    for side in (-1, 1):
        box(y, y + 0.022, 0.023, 0.034, 0.0014, HOLE, 0, side * 0.0168)
box(-0.030, 0.225, 0.045, 0.051, 0.0150, POLYMER, 0.0010)
for i in range(6):
    box(0.120 + i * 0.017, 0.126 + i * 0.017, 0.0505, 0.0520, 0.0152, HOLE, 0)
# Coronha vazada, apoio do rosto e soleira.
solid([(-0.150, 0.026), (-0.036, 0.020), (-0.036, 0.042), (-0.150, 0.046)], 0.0220, POLYMER, 0.0025)
solid([(-0.150, -0.026), (-0.126, -0.026), (-0.120, 0.030), (-0.150, 0.030)], 0.0220, POLYMER, 0.0025)
solid([(-0.128, -0.018), (-0.046, 0.012), (-0.036, 0.026), (-0.128, -0.002)], 0.0180, POLYMER, 0.0020)
box(-0.125, -0.060, 0.044, 0.056, 0.0260, POLYMER, 0.0040)
box(-0.160, -0.148, -0.030, 0.050, 0.0270, HOLE, 0.0030)
# Punho, carregador, guarda-mato e gatilho.
solid([(0.020, 0.012), (-0.024, 0.012), (-0.041, -0.054), (0.001, -0.056)], 0.0260, POLYMER, 0.0045)
solid([(0.050, 0.012), (0.088, 0.012), (0.090, -0.034), (0.054, -0.030)], 0.0210, STEEL, 0.0020)
box(0.012, 0.052, -0.0190, -0.0135, 0.0110, POLYMER, 0.0012)
solid([(0.028, 0.012), (0.035, 0.012), (0.036, -0.008), (0.032, -0.008)], 0.0060, STEEL, 0.0008)
# Luneta: tubo, ocular, objetiva, torres e os dois anéis.
SCOPE = 0.076
tube(-0.010, 0.095, SCOPE, 0.0115, STEEL)
tube(-0.045, -0.012, SCOPE, 0.0165, POLYMER)
tube(-0.014, 0.002, SCOPE, 0.0165, POLYMER, 12, 0.0115)
tube(0.085, 0.108, SCOPE, 0.0115, POLYMER, 12, 0.0205)
tube(0.106, 0.150, SCOPE, 0.0205, POLYMER)
tube(0.1490, 0.1506, SCOPE, 0.0165, GLASS)
tube(-0.0456, -0.0440, SCOPE, 0.0130, GLASS)
box(0.034, 0.054, SCOPE + 0.008, SCOPE + 0.024, 0.0190, POLYMER, 0.0040)
box(0.035, 0.053, SCOPE - 0.009, SCOPE + 0.009, 0.0180, POLYMER, 0.0040, 0.0140)
for y in (0.012, 0.068):
    box(y, y + 0.012, 0.050, SCOPE + 0.0135, 0.0275, STEEL, 0.0030)

for obj in bpy.context.collection.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
gun = bpy.context.view_layer.objects.active
gun.name = gun.data.name = "rifle_precisao"
SIZE = 1.10  # pedido do dono: 66% da altura do agente; cresce a partir do punho
gun.data.transform(Matrix.Scale(SIZE, 4))
gun.data.update()
gun.data.calc_loop_triangles()
print("RIFLE triângulos", len(gun.data.loop_triangles), "tamanho", round(max(v.co.y for v in gun.data.vertices) - min(v.co.y for v in gun.data.vertices), 3))
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "rifle_precisao.glb"), export_format="GLB", use_selection=True
)

# Ficha para conferir: um lado, o outro lado e a frente.
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1500, 900
scene.world = bpy.data.worlds.new("mundo")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.56, 0.58, 1)
for place, angle in (((-0.12, 0, 0.12), -90), ((-0.02, 0, -0.06), 90), ((0.05, 0, -0.24), 215)):
    copy = gun if angle == -90 else gun.copy()
    if copy is not gun:
        bpy.context.collection.objects.link(copy)
    copy.rotation_euler = (0, 0, math.radians(angle))
    copy.location = place
for power, spot in ((3.0, (0.6, -1, 1.2)), (1.6, (-1, -0.6, 0.4))):
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sun.data.energy = power
    sun.rotation_euler = Vector(spot).to_track_quat("Z", "Y").to_euler()
    bpy.context.collection.objects.link(sun)
camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
camera.data.type, camera.data.ortho_scale = "ORTHO", 1.1
camera.location = (0, -2, 0.35)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
bpy.context.collection.objects.link(camera)
scene.camera = camera
scene.render.filepath = os.path.join(HERE, "ficha.png")
bpy.ops.render.render(write_still=True)
