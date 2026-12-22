"""agente_1_rig.glb + anim/*.glb (Tripo) -> agente_1_rig_godot.glb, que o Godot abre.

Cada clipe vira uma animação com o nome do arquivo. O avanço do quadril sai (o movimento vem do
código); o balanço para cima, para baixo e para os lados fica.

    blender -b --factory-startup --python art_source/agente_1/converter_rig.py
"""

import glob
import os

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
IMPORT = {"disable_bone_shape": True}
LOOPS = ("run", "walk", "idle")
SEAM_FRAMES = 10


def bind(rig, action):
    rig.animation_data_create()
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]


def keep_in_place(rig, action):
    """Tira do quadril o deslocamento médio na horizontal e centra o ciclo na origem."""
    scene = bpy.context.scene
    first, last = (round(f) for f in action.frame_range)
    hip = rig.pose.bones["Hip"]
    rest = rig.data.bones["Hip"].matrix_local.translation
    frames = range(first, last + 1)
    poses = []
    for frame in frames:
        scene.frame_set(frame)
        poses.append(hip.matrix.copy())
    drift = (poses[-1].translation - poses[0].translation) / (last - first)
    up = rig.matrix_world.to_3x3().inverted() @ Vector((0, 0, 1))
    drift -= up * drift.dot(up)
    moved = [p.translation - drift * i for i, p in enumerate(poses)]
    center = sum(moved[:-1], Vector()) / (len(moved) - 1) - rest
    center -= up * center.dot(up)
    for frame, pose, place in zip(frames, poses, moved):
        scene.frame_set(frame)
        hip.matrix = Matrix.Translation(place - center - pose.translation) @ pose
        hip.keyframe_insert("location", frame=frame)
    seconds = (last - first) / scene.render.fps
    print(f"ANIM {action.name}: {seconds:.2f} s, avanço retirado {drift.length * (last - first):.3f}")


def close_loop(rig, action):
    """Leva os últimos quadros até a pose do primeiro, para a repetição não dar tranco."""
    scene = bpy.context.scene
    first, last = (round(f) for f in action.frame_range)

    def read(frame):
        scene.frame_set(frame)
        return {
            b.name: (b.matrix_basis.to_translation(), b.matrix_basis.to_quaternion())
            for b in rig.pose.bones
        }

    start, end = read(first), read(last)
    blended = {f: read(f) for f in range(last - SEAM_FRAMES + 1, last + 1)}
    before = read(last - SEAM_FRAMES)
    for bone in rig.pose.bones:
        bone["last_turn"] = before[bone.name][1][:]
        curve_turn = bone.rotation_quaternion
        if curve_turn.dot(before[bone.name][1]) < 0:
            bone["last_turn"] = [-x for x in before[bone.name][1]]
    for frame, pose in blended.items():
        t = (frame - last + SEAM_FRAMES) / SEAM_FRAMES
        t = t * t * (3 - 2 * t)
        for name, (place, turn) in pose.items():
            bone = rig.pose.bones[name]
            fix = start[name][1] @ end[name][1].inverted()
            if fix.w < 0:
                fix.negate()
            bone.rotation_mode = "QUATERNION"
            bone.location = place + (start[name][0] - end[name][0]) * t
            new_turn = Quaternion().slerp(fix, t) @ turn
            if Quaternion(bone["last_turn"]).dot(new_turn) < 0:
                new_turn.negate()
            bone["last_turn"] = new_turn[:]
            bone.rotation_quaternion = new_turn
            bone.keyframe_insert("location", frame=frame)
            bone.keyframe_insert("rotation_quaternion", frame=frame)
    for bone in rig.pose.bones:
        del bone["last_turn"]


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "agente_1_rig.glb"), **IMPORT)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for path in sorted(glob.glob(os.path.join(HERE, "anim", "*.glb"))):
    old_objects, old_actions = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path, **IMPORT)
    action = (set(bpy.data.actions) - old_actions).pop()
    for extra in set(bpy.data.objects) - old_objects:
        bpy.data.objects.remove(extra)
    action.name = os.path.splitext(os.path.basename(path))[0]
    action.use_fake_user = True
    bind(rig, action)
    keep_in_place(rig, action)
    if action.name in LOOPS:
        close_loop(rig, action)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "agente_1_rig_godot.glb"),
    export_format="GLB",
    export_animation_mode="ACTIONS",
)
