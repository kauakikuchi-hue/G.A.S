"""<nome>_rig.glb (Tripo) + anim_monstro.py -> <pasta do jogo>/<nome>.glb.

    blender -b --factory-startup --python art_source/monstros/converter.py -- perseguidor
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import anim_monstro as anim  # noqa: E402
import heroi  # noqa: E402
from estilos import STYLES  # noqa: E402

name = sys.argv[-1]
style = STYLES[name]
TEXTURE = 1024


def graft(rig, meshes, plan):
    """Perna que a Tripo deixou sem osso: copia a do outro lado, com os pesos espelhados."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for old, new in plan["bones"]:
        source, bone = bones[old], bones.new(new)
        bone.head = source.head * Vector((-1, 1, 1))
        bone.tail = source.tail * Vector((-1, 1, 1))
        bone.roll = -source.roll
        up = source.parent.name
        bone.parent = bones[dict(plan["bones"]).get(up, up)]
    bpy.ops.object.mode_set(mode="OBJECT")
    swap = dict(plan["bones"] + plan["swap"])
    for obj in meshes:
        tree = KDTree(len(obj.data.vertices))
        for vertex in obj.data.vertices:
            tree.insert(vertex.co, vertex.index)
        tree.balance()
        titles = [group.name for group in obj.vertex_groups]
        weights = [
            {titles[g.group]: g.weight for g in v.groups if g.weight > 0} for v in obj.data.vertices]
        for title in swap.values():
            if title not in obj.vertex_groups:
                obj.vertex_groups.new(name=title)
        moved = {old for old, _ in plan["bones"]}
        for vertex in obj.data.vertices:
            if vertex.co.x < 0.01:
                continue
            _, twin, _ = tree.find(vertex.co * Vector((-1, 1, 1)))
            share = sum(w for title, w in weights[twin].items() if title in moved)
            if share < 0.02:
                continue
            for title in weights[vertex.index]:
                obj.vertex_groups[title].remove([vertex.index])
            for title, weight in weights[twin].items():
                obj.vertex_groups[swap.get(title, title)].add([vertex.index], weight, "REPLACE")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 60
bpy.ops.import_scene.gltf(
    filepath=os.path.join(HERE, name + "_rig.glb"), disable_bone_shape=True
)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
# O modelo da Tripo olha para +X; o jogo quer -Y no Blender.
face = Matrix.Rotation(math.radians(-90 - style.get("yaw", 0)), 4, "Z")
for obj in meshes:
    world = obj.matrix_world.copy()
    obj.parent = None
    obj.matrix_world = face @ world
rig.matrix_world = face @ rig.matrix_world
bpy.ops.object.select_all(action="DESELECT")
for obj in [rig, *meshes]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for obj in meshes:
    obj.parent = rig
    obj.name = obj.data.name = name
if "graft" in style:
    graft(rig, meshes, style["graft"])
for image in bpy.data.images:
    if image.size[0] > TEXTURE:
        image.scale(TEXTURE, TEXTURE)

KINDS = {"biped": anim.Biped, "crawler": anim.Crawler, "hero": heroi.Hero}
maker = KINDS[style["kind"]](rig, style)
clips = maker.clips()
for clip, poses in clips.items():
    anim.write(rig, clip, poses)
pace = " ".join("%s %.4f" % item for item in maker.steps.items())
print("PRONTO", name, len(clips), "velocidade do passo", pace)
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
out = os.path.join(HERE, "..", "..", style["folder"], name + ".glb")
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=out,
    export_format="GLB",
    export_animation_mode="ACTIONS",
    export_force_sampling=True,
    export_optimize_animation_size=True,
    export_image_format="JPEG",
    export_jpeg_quality=88,
)
