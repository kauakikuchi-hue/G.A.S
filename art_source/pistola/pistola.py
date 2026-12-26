"""Pistola dos agentes 1, 3 e 5, feita só com código -> pistola.glb e ficha.png.

    blender -b --factory-startup --python art_source/pistola/pistola.py

Eixos: y = frente, z = cima. A origem fica no meio do punho, onde a mão fecha.
Medidas em unidades do modelo do agente (1 = altura dele, quase).
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GRIP_TILT = 0.30  # quanto o punho recua para cada unidade que desce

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
DOT = material("mira", (0.85, 0.85, 0.82), 0.0, 0.6)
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


def tube(y0, y1, z, radius, mat, sides=12):
    mesh = bmesh.new()
    spin = Matrix.Translation((0, (y0 + y1) / 2, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    bmesh.ops.create_cone(
        mesh, cap_ends=True, segments=sides, radius1=radius, radius2=radius, depth=y1 - y0,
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


# Ferrolho: chanfrado na boca, com ranhuras atrás e a janela de ejeção à direita.
solid(
    [(-0.030, 0.0165), (0.122, 0.0165), (0.122, 0.040), (0.116, 0.046), (-0.030, 0.046)],
    0.0265, STEEL, 0.0022,
)
for i in range(5):
    y = -0.024 + i * 0.0058
    for side in (-1, 1):
        box(y, y + 0.0026, 0.021, 0.041, 0.0012, HOLE, 0, side * 0.0131)
box(0.040, 0.070, 0.031, 0.0465, 0.0150, HOLE, 0, 0.0062)
# Cano, haste da mola e miras.
tube(0.110, 0.1245, 0.0345, 0.0072, STEEL)
tube(0.1200, 0.1250, 0.0345, 0.0046, HOLE)
box(-0.028, -0.020, 0.0455, 0.0525, 0.0180, POLYMER, 0.0008)
box(0.107, 0.114, 0.0455, 0.0520, 0.0050, POLYMER, 0.0006)
for side in (-0.0055, 0.0055):
    box(-0.0286, -0.0278, 0.0480, 0.0508, 0.0028, DOT, 0, side)
# Armação, com trilho na frente e rabo de castor atrás.
solid(
    [(-0.036, 0.0165), (-0.030, 0.0060), (0.030, 0.0030), (0.108, 0.0050), (0.112, 0.0170)],
    0.0235, POLYMER, 0.0014,
)
for y in (0.078, 0.092):
    box(y, y + 0.005, 0.0020, 0.0070, 0.0240, POLYMER, 0.0006)


def grip(z, front, back):
    shift = z * GRIP_TILT
    return (front + shift, z), (back + shift, z)


# Punho inclinado, com o carregador saindo embaixo.
top, bottom = grip(0.010, 0.017, -0.025), grip(-0.056, 0.018, -0.024)
solid([top[0], top[1], bottom[1], bottom[0]], 0.0250, POLYMER, 0.0040)
for z in (-0.012, -0.024, -0.036, -0.046):
    front, back = grip(z, 0.012, -0.018)
    for side in (-1, 1):
        box(back[0], front[0], z, z + 0.0055, 0.0012, HOLE, 0, side * 0.0124)
low, lower = grip(-0.055, 0.021, -0.025), grip(-0.063, 0.022, -0.024)
solid([low[0], low[1], lower[1], lower[0]], 0.0265, STEEL, 0.0016)
# Guarda-mato e gatilho.
for outline in (
    [(0.054, 0.006), (0.060, 0.006), (0.060, -0.018), (0.054, -0.018)],
    [(0.010, -0.0225), (0.057, -0.0225), (0.060, -0.017), (0.010, -0.017)],
):
    solid(outline, 0.0110, POLYMER, 0.0012)
solid([(0.028, 0.004), (0.035, 0.004), (0.036, -0.011), (0.032, -0.011)], 0.0060, STEEL, 0.0008)

for obj in bpy.context.collection.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
gun = bpy.context.view_layer.objects.active
gun.name = gun.data.name = "pistola"
gun.data.calc_loop_triangles()
print("PISTOLA triângulos", len(gun.data.loop_triangles), "tamanho", [round(d, 3) for d in gun.dimensions])
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "pistola.glb"), export_format="GLB", use_selection=True
)

# Ficha para conferir: um lado, o outro lado e a frente.
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1500, 420
scene.world = bpy.data.worlds.new("mundo")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.56, 0.58, 1)
for place, angle in ((-0.17, 90), (0.02, -90), (0.22, 215)):
    copy = gun if angle == -90 else gun.copy()
    if copy is not gun:
        bpy.context.collection.objects.link(copy)
    copy.rotation_euler = (0, 0, math.radians(angle))
    copy.location = (place, 0, 0.005)
for power, spot in ((3.0, (0.6, -1, 1.2)), (1.6, (-1, -0.6, 0.4))):
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sun.data.energy = power
    sun.rotation_euler = Vector(spot).to_track_quat("Z", "Y").to_euler()
    bpy.context.collection.objects.link(sun)
camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
camera.data.type, camera.data.ortho_scale = "ORTHO", 0.62
camera.location = (0, -2, 0.35)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
bpy.context.collection.objects.link(camera)
scene.camera = camera
scene.render.filepath = os.path.join(HERE, "ficha.png")
bpy.ops.render.render(write_still=True)
