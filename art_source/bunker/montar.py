"""Ferramentas das peças da missão, em cima de art_source/base/oficina.py: medidas do jogo (x comprimento,
y altura, z frente) e peças do kit de fábrica do Kenney tiradas do .zip em KENNEY/.
"""

import math
import os
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "base"))
import oficina  # noqa: E402
from oficina import bend, lathe, rod, soft  # noqa: E402,F401
import bpy  # noqa: E402
from mathutils import Euler, Matrix  # noqa: E402

ROOT = os.path.join(HERE, "..", "..")
KIT = os.path.join(ROOT, "KENNEY", "kenney_factory-kit_3.0.zip")
oficina.OUT = os.path.join(ROOT, "levels", "bunker", "pieces")
oficina.VIEW.update({name: (0.3, 0.3, 0.32) for name in (
    "peca", "peca_caixa", "peca_cano", "aco_sala", "aco_fundo", "cano_sala", "persiana_sala", "tela_sala", "vidro_sala",
    "frasco_verde", "frasco_ambar", "peca_arquivo", "tampo_sala", "saco_sala", "nota", "nota_escura")})
# Eixos: jogo (x, y, z) = Blender (x, -z, y).
FLIP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
unpacked = tempfile.mkdtemp()

def bake(path, place, material, joints=None):
    """Importa um .glb, dobra as juntas e põe a malha pronta no lugar. `material` troca cada nome."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    fresh = [o for o in bpy.data.objects if o not in before]
    for obj in fresh:
        for part, turn in (joints or {}).items():
            if obj.name.split(".")[0] == part:
                obj.rotation_mode = "XYZ"
                obj.rotation_euler = Euler((0, math.radians(-turn), 0))
    bpy.context.view_layer.update()
    for obj in fresh:
        if obj.type != "MESH":
            continue
        data = obj.data.copy()
        data.transform(FLIP @ place @ FLIP.inverted() @ obj.matrix_world)
        for i, slot in enumerate(data.materials):
            data.materials[i] = oficina.paint(material(slot.name.split(".")[0]))
        baked = bpy.data.objects.new("parte", data)
        bpy.context.collection.objects.link(baked)
        oficina.parts.append(baked)
    for obj in fresh:
        bpy.data.objects.remove(obj)


def kit(name, at, yaw=0.0, size=(1, 1, 1), mat="peca", joints=None):
    """Peça do Kenney. `joints` gira as partes com nome, em graus, em volta do eixo z."""
    path = os.path.join(unpacked, name + ".glb")
    if not os.path.exists(path):
        with zipfile.ZipFile(KIT) as pack:
            for inside in (name + ".glb", "Textures/colormap.png"):
                target = os.path.join(unpacked, inside)
                os.makedirs(os.path.dirname(target), exist_ok=True)
                with open(target, "wb") as out:
                    out.write(pack.read("Models/GLB format/" + inside))
    if isinstance(size, (int, float)):
        size = (size, size, size)
    place = Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Diagonal((*size, 1))
    bake(path, place, lambda slot: "vidro_sala" if "glass" in slot else mat, joints)


def from_base(name, yaw=0.0, size=(1, 1, 1)):
    """Peça que a base já tem."""
    path = os.path.join(ROOT, "levels", "base", "props", name + ".glb")
    bake(path, Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Diagonal((*size, 1)), lambda slot: slot)


def bx(size, at, mat="aco_sala", bevel=0.012, yaw=0.0, tilt=0.0):
    turn = [("Z", yaw)] if yaw else []
    turn += [("X", tilt)] if tilt else []
    return oficina.box((size[0], size[2], size[1]), (at[0], -at[2], at[1]), mat, bevel, turn)


def p3(points):
    return [(x, -z, y) for x, y, z in points]


def turned(profile, at, mat, sides=16, lying=None, hollow=False):
    """Peça redonda. `lying` "x" ou "z" deita a peça nesse eixo; `hollow` não põe tampas."""
    turn = {"x": [("Y", 90)], "z": [("X", 90)], None: None}[lying]
    return lathe(profile, (at[0], -at[2], at[1]), mat, sides, turn, hollow)


def tube(a, b, radius, mat, sides=8):
    return rod(p3([a, b]), radius, mat, sides)


def done(name):
    oficina.export(name)
