"""agente_1_rig.glb + anim/*.glb (Tripo) -> agente_1_rig_godot.glb, que o Godot abre.

Recorta o trecho útil de cada clipe, segura no lugar os que se movem e fecha a emenda dos que
repetem.

    blender -b --factory-startup --python art_source/agente_1/converter_rig.py
"""

import os

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
IMPORT = {"disable_bone_shape": True}
SEAM_FRAMES = 10
# nome no jogo: (arquivo, primeiro quadro, último quadro ou None, repete, no lugar)
CLIPS = {
    "idle": ("idle", 0, None, True, False),
    "run": ("run", 0, None, True, True),
    "attack_basic": ("slash", 24, 96, False, False),
    "shoot": ("shoot", 95, 160, True, True),
    "death": ("fall", 0, 66, False, False),
    "downed": ("hurt", 0, None, True, True),
}


def bind(rig, action):
    if rig.animation_data is None:
        rig.animation_data_create()
    rig.animation_data.action = action
    if action.slots:
        rig.animation_data.action_slot = action.slots[0]


def sample(rig, source, first, last):
    """Pose de cada osso, quadro a quadro, e a posição do quadril no espaço do esqueleto."""
    bind(rig, source)
    first_key, last_key = (round(f) for f in source.frame_range)
    last = last_key if last is None else last
    assert first_key <= first < last <= last_key, source.name
    poses, hips = [], []
    for frame in range(first, last + 1):
        bpy.context.scene.frame_set(frame)
        poses.append(
            {
                b.name: [b.matrix_basis.to_translation(), b.matrix_basis.to_quaternion()]
                for b in rig.pose.bones
            }
        )
        hips.append(rig.pose.bones["Hip"].matrix.copy())
    return poses, hips


def hold_in_place(rig, poses, hips):
    """Tira o avanço médio do quadril na horizontal e centra o ciclo na origem."""
    up = rig.matrix_world.to_3x3().inverted() @ Vector((0, 0, 1))
    up.normalize()
    count = len(hips) - 1
    drift = (hips[-1].translation - hips[0].translation) / count
    drift -= up * drift.dot(up)
    places = [h.translation - drift * i for i, h in enumerate(hips)]
    center = sum(places[:-1], Vector()) / count - rig.data.bones["Hip"].matrix_local.translation
    center -= up * center.dot(up)
    bone = rig.pose.bones["Hip"]
    for pose, hip, place in zip(poses, hips, places):
        wanted = Matrix.Translation(place - center - hip.translation) @ hip
        # O pai do quadril (BoneRoot) não se mexe, então a conversão vale para todo quadro.
        basis = rig.convert_space(
            pose_bone=bone, matrix=wanted, from_space="POSE", to_space="LOCAL"
        )
        pose["Hip"][0] = basis.to_translation()


def close_loop(poses):
    """Leva os últimos quadros até a pose do primeiro, para a repetição não dar tranco."""
    start, last = poses[0], len(poses) - 1
    end = {name: (place.copy(), turn.copy()) for name, (place, turn) in poses[-1].items()}
    for step in range(1, SEAM_FRAMES + 1):
        t = step / SEAM_FRAMES
        t = t * t * (3 - 2 * t)
        for name, pair in poses[last - SEAM_FRAMES + step].items():
            fix = start[name][1] @ end[name][1].inverted()
            if fix.w < 0:
                fix.negate()
            pair[0] = pair[0] + (start[name][0] - end[name][0]) * t
            pair[1] = Quaternion().slerp(fix, t) @ pair[1]


def write(rig, name, poses):
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data.action = action
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
        previous = None
        for frame, pose in enumerate(poses):
            place, turn = pose[bone.name]
            if previous and previous.dot(turn) < 0:
                turn = -turn
            previous = turn
            bone.location, bone.rotation_quaternion = place, turn
            bone.keyframe_insert("location", frame=frame)
            bone.keyframe_insert("rotation_quaternion", frame=frame)
    seconds = (len(poses) - 1) / bpy.context.scene.render.fps
    print(f"ANIM {name}: {seconds:.2f} s")


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "agente_1_rig.glb"), **IMPORT)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for name, (source_name, first, last, loops, in_place) in CLIPS.items():
    old_objects, old_actions = set(bpy.data.objects), set(bpy.data.actions)
    path = os.path.join(HERE, "anim", source_name + ".glb")
    bpy.ops.import_scene.gltf(filepath=path, **IMPORT)
    source = (set(bpy.data.actions) - old_actions).pop()
    for extra in set(bpy.data.objects) - old_objects:
        bpy.data.objects.remove(extra)
    poses, hips = sample(rig, source, first, last)
    if in_place:
        hold_in_place(rig, poses, hips)
    if loops:
        close_loop(poses)
    source.name = "origem_" + source_name
    write(rig, name, poses)
    rig.animation_data.action = None
    bpy.data.actions.remove(source)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "agente_1_rig_godot.glb"),
    export_format="GLB",
    export_animation_mode="ACTIONS",
)
