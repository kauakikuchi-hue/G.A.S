"""A placa que o Brutamontes e o capanga grande seguram: laje de porta de bunker arrancada.

Forma do escudo do Bulwark, do Darktide: cantos cortados, moldura grossa, fresta de visão e
rebites. Atrás ficam as nervuras. A mão segura a borda de cima.

    python art_source/corpos/pintar.py . placa
    blender -b --factory-startup --python art_source/corpos/placa.py
    python art_source/corpos/vestir.py placa
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "enemies", "models", "placa.glb")
WIDE, TALL = 2.16, 1.34
CUT = 0.17
## Quanto as pontas ficam atrás do meio.
CURVE = 0.13
RIVETS = [(x, y) for x in (-0.93, -0.31, 0.31, 0.93) for y in (-0.575, 0.575)]
## Onde a mão esquerda segura: a borda de cima, longe do meio.
GRIP = (0.62, 0.66)

bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bmesh.new()


def octagon(shrink, cut):
    w, h = WIDE / 2 - shrink, TALL / 2 - shrink
    return [(-w + cut, -h), (w - cut, -h), (w, -h + cut), (w, h - cut),
            (w - cut, h), (-w + cut, h), (-w, h - cut), (-w, -h + cut)]


def prism(points, back, front, hole=None):
    """Laje entre `back` e `front`; com `hole`, vira moldura."""
    made = [[mesh.verts.new((x, y, z)) for x, y in points] for z in (back, front)]
    count = len(points)
    for i in range(count):
        j = (i + 1) % count
        mesh.faces.new((made[0][i], made[0][j], made[1][j], made[1][i]))
    if hole is None:
        mesh.faces.new(made[1])
        mesh.faces.new(made[0][::-1])
        return
    inner = [[mesh.verts.new((x, y, z)) for x, y in hole] for z in (back, front)]
    for i in range(count):
        j = (i + 1) % count
        mesh.faces.new((inner[0][j], inner[0][i], inner[1][i], inner[1][j]))
        mesh.faces.new((made[1][i], made[1][j], inner[1][j], inner[1][i]))
        mesh.faces.new((made[0][j], made[0][i], inner[0][i], inner[0][j]))


def block(center, size):
    x, y, z = center
    a, b, c = (s / 2 for s in size)
    prism([(x - a, y - b), (x + a, y - b), (x + a, y + b), (x - a, y + b)], z - c, z + c)


# Chapa em três partes, para a fresta ser um buraco de verdade.
SLIT = (0.46, 0.33, 0.42)  # meia largura, pé e topo da fresta
low = [p for p in octagon(0.05, CUT) if p[1] < 0]
side = WIDE / 2 - 0.05
prism(low[:2] + [low[2], (side, SLIT[1]), (-side, SLIT[1]), low[3]], -0.035, 0.0)
top = TALL / 2 - 0.05
prism([(-side, SLIT[2]), (side, SLIT[2]), (side, top - CUT), (side - CUT, top), (CUT - side, top),
       (-side, top - CUT)], -0.035, 0.0)
for way in (-1, 1):
    block((way * (side + SLIT[0]) / 2, (SLIT[1] + SLIT[2]) / 2, -0.0175),
          (side - SLIT[0], SLIT[2] - SLIT[1], 0.035))
prism(octagon(0, CUT), -0.05, 0.045, octagon(0.11, CUT * 0.86))
rim = SLIT[0] + 0.045
prism([(-rim, SLIT[1] - 0.04), (rim, SLIT[1] - 0.04), (rim, SLIT[2] + 0.04), (-rim, SLIT[2] + 0.04)],
      0.0, 0.03,
      [(-SLIT[0], SLIT[1]), (SLIT[0], SLIT[1]), (SLIT[0], SLIT[2]), (-SLIT[0], SLIT[2])])
# Dobradiças arrancadas e nervuras de trás.
for y in (-0.34, 0.30):
    block((WIDE / 2 + 0.03, y, -0.01), (0.10, 0.17, 0.07))
for x in (-0.72, 0.72):
    block((x, -0.06, -0.06), (0.09, 1.0, 0.06))
block((0, -0.42, -0.06), (1.7, 0.09, 0.05))
bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces[:])
bmesh.ops.bevel(mesh, geom=[e for e in mesh.edges if e.calc_face_angle(0) > 0.7], offset=0.008,
                segments=1, affect="EDGES")
for x, y in RIVETS:
    made = bmesh.ops.create_uvsphere(mesh, u_segments=10, v_segments=6, radius=0.036)
    bmesh.ops.scale(mesh, verts=made["verts"], vec=(1, 1, 0.6))
    bmesh.ops.translate(mesh, verts=made["verts"], vec=(x, y, 0.045))
# Cortes em pé, para a laje poder curvar.
for i in range(-4, 5):
    geometry = mesh.verts[:] + mesh.edges[:] + mesh.faces[:]
    bmesh.ops.bisect_plane(mesh, geom=geometry, plane_co=(i * 0.215 + 0.01, 0, 0), plane_no=(1, 0, 0))
sheet = mesh.loops.layers.uv.new("UVMap")
for face in mesh.faces:
    for loop in face.loops:
        x, y, z = loop.vert.co
        loop[sheet].uv = (min(max(x / WIDE + 0.5, 0.004), 0.996), y / TALL + 0.5)
for vert in mesh.verts:
    vert.co.z -= CURVE * (vert.co.x / (WIDE / 2)) ** 2
# No jogo: largura em X, altura em Y e a frente para -Z.
bmesh.ops.transform(mesh, matrix=Matrix.Rotation(math.pi, 4, "Y"), verts=mesh.verts[:])
bmesh.ops.transform(mesh, matrix=Matrix.Rotation(math.pi / 2, 4, "X"), verts=mesh.verts[:])

data = bpy.data.meshes.new("placa")
mesh.to_mesh(data)
data.shade_smooth()
data.set_sharp_from_angle(angle=math.radians(38))
body = bpy.data.objects.new("placa", data)
bpy.context.scene.collection.objects.link(body)
material = bpy.data.materials.new("placa")
material.use_nodes = True
picture = material.node_tree.nodes.new("ShaderNodeTexImage")
picture.image = bpy.data.images.load(os.path.join(HERE, "mapas", "placa_cor.jpg"))
picture.image.name = "cor"
shader = material.node_tree.nodes["Principled BSDF"]
material.node_tree.links.new(picture.outputs["Color"], shader.inputs["Base Color"])
data.materials.append(material)
grip = bpy.data.objects.new("alca", None)
grip.location = Vector((-GRIP[0], 0.0, GRIP[1]))
bpy.context.scene.collection.objects.link(grip)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="JPEG",
                          export_animations=False)
data.calc_loop_triangles()
print("PLACA", len(data.loop_triangles), "triângulos", [round(v, 3) for v in body.dimensions])
