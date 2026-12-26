"""As finalizações no balcão do barman: a arma do jogo na pose do golpe, em levels/lobby/props/goods/.

Metros do jogo, frente em -y, apoiada em z = 0.

    blender -b --factory-startup --python art_source/equipe/finalizacoes.py
"""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.dont_write_bytecode = True

# As ferramentas e as cores são as dos móveis; aqui só não se refazem os móveis.
MOVEIS = os.path.join(ROOT, "art_source", "clube", "moveis.py")
source = open(MOVEIS, encoding="utf-8").read()
exec(source.split('\nstool("stool"')[0].replace("__file__", repr(MOVEIS)))
OUT = os.path.join(OUT, "goods")

STEEL = material("aco", (0.30, 0.32, 0.35), 0.32, 0.75)
SLAB = material("piso", (0.16, 0.155, 0.17), 0.9)
HOLE = material("furo", (0.004, 0.004, 0.005), 0.9)


def weapon(name, turn, size):
    """A arma do jogo, girada e apoiada no balcão."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "agents", "weapons", name + ".glb"))
    new = [obj for obj in bpy.data.objects if obj not in before]
    meshes = [obj for obj in new if obj.type == "MESH"]
    for obj in meshes:
        obj.data = obj.data.copy()
        obj.data.transform(obj.matrix_world)
        obj.parent = None
        obj.matrix_world = Matrix()
    points = [v.co for obj in meshes for v in obj.data.vertices]
    middle = sum(points, points[0] * 0) / len(points)
    long = max((p - middle).length for p in points) * 2
    place = turn @ Matrix.Scale(size / long, 4) @ Matrix.Translation(-middle)
    for obj in meshes:
        obj.data.transform(place)
    low = min(v.co.z for obj in meshes for v in obj.data.vertices)
    for obj in meshes:
        obj.data.transform(Matrix.Translation((0, 0, -low)))
        parts.append(obj)
    for obj in new:
        if obj.type != "MESH":
            bpy.data.objects.remove(obj)


def slab(radius, shards, lift, gap):
    """Piso rachado em cunhas; cada uma levanta a borda de fora, como se o golpe viesse do meio."""
    dice = random.Random(4)
    cuts = sorted(math.tau * (i + dice.uniform(-0.28, 0.28)) / shards for i in range(shards))
    for i, start in enumerate(cuts):
        end = cuts[(i + 1) % shards] + (math.tau if i == shards - 1 else 0)
        ring = [(0.0, 0.0)] + [(radius * dice.uniform(0.82, 1.08) * math.cos(a), radius * dice.uniform(0.82, 1.08) * math.sin(a))
                               for a in (start, (start + end) / 2, end)]
        way = (start + end) / 2
        tip = lift * dice.uniform(0.3, 1.0)
        verts = []
        for z in (0.0, 0.026):
            for x, y in ring:
                away = math.hypot(x, y) / radius
                verts.append((x + gap * math.cos(way), y + gap * math.sin(way), z + tip * away))
        faces = [(3, 2, 1, 0), (4, 5, 6, 7)] + [(k, (k + 1) % 4, (k + 1) % 4 + 4, k + 4) for k in range(4)]
        mesh = bpy.data.meshes.new("lasca")
        mesh.from_pydata(verts, [], faces)
        mesh.materials.append(SLAB)
        obj = bpy.data.objects.new("lasca", mesh)
        bpy.context.collection.objects.link(obj)
        parts.append(obj)


def raise_all(height):
    for obj in parts:
        obj.data.transform(Matrix.Translation((0, 0, height)))


# Coronhada: o fuzil de coronha para baixo, rachando o piso
weapon("assault_rifle", Matrix.Rotation(math.radians(12), 4, "Y") @ Matrix.Rotation(math.radians(90), 4, "X"), 0.46)
raise_all(0.016)
slab(0.135, 7, 0.032, 0.006)
export("finish_coronha")

# Tiro: a pistola apontada para o chão, o furo e o estojo ao lado
weapon("pistol", Matrix.Rotation(math.radians(-68), 4, "X"), 0.30)
raise_all(0.055)
slab(0.15, 6, 0.010, 0.003)
lathe([(0.017, 0.0), (0.017, 0.002), (0.001, 0.002)], (0.0, -0.075, 0.030), HOLE, 16)
lathe([(0.011, 0), (0.012, 0.004), (0.012, 0.040), (0.010, 0.040)], (0.075, -0.06, 0.044), BRASS, 14, ("Y", 90))
export("finish_tiro")
