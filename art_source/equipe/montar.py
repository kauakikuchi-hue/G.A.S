"""Agentes 3, 4 e 5 sobre o corpo do 1.

3 e 5: só a textura com o número (agente_N.jpg); o jogo usa o corpo e as animações do agente 1.
4: textura e animações de arma longa -> agente_4.glb.

    blender -b --factory-startup --python art_source/equipe/montar.py -- 4
"""

import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "..", "agente_2")]
sys.dont_write_bytecode = True
import montar as two  # noqa: E402

number = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = two.FPS
bpy.ops.import_scene.gltf(filepath=two.SOURCE, disable_bone_shape=True)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for track in rig.animation_data.nla_tracks:
    track.mute = True
rig.animation_data.action = None
for bone in rig.pose.bones:
    bone.matrix_basis.identity()
two.change_number(
    max(meshes, key=lambda o: len(o.data.vertices)), os.path.join(HERE, f"numero_{number}.png")
)
image = next(i for i in bpy.data.images if "basecolor" in i.name)
if number == "4":
    two.anim_rifle.HOLD = 0.135
    two.rifle_moves(rig, two.anim_rifle.MADE_AUTO)
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    for obj in meshes:
        obj.name = obj.name.replace("agente_1", "agente_4")
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(HERE, "agente_4.glb"),
        export_format="GLB",
        export_image_format="JPEG",
        export_image_quality=92,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_optimize_animation_size=True,
    )
else:
    scene = bpy.context.scene
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 92
    scene.view_settings.view_transform = "Standard"
    image.save_render(os.path.join(HERE, f"agente_{number}.jpg"), scene=scene)
print("PRONTO", number)
