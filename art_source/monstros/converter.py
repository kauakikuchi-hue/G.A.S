"""<nome>_rig.glb (Tripo) + anim_monstro.py -> <pasta do jogo>/<nome>.glb.

    blender -b --factory-startup --python art_source/monstros/converter.py -- perseguidor
"""

import math
import os
import sys

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import anim_monstro as anim  # noqa: E402
from estilos import STYLES  # noqa: E402

name = sys.argv[-1]
style = STYLES[name]
TEXTURE = 1024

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
for image in bpy.data.images:
    if image.size[0] > TEXTURE:
        image.scale(TEXTURE, TEXTURE)

maker = (anim.Biped if style["kind"] == "biped" else anim.Crawler)(rig, style)
clips = maker.clips()
for clip, poses in clips.items():
    anim.write(rig, clip, poses)
print("PRONTO", name, len(clips), "velocidade do passo %.4f" % maker.walk_speed)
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
