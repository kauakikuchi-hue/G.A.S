"""agente_1_rig.glb + anim/*.glb (Tripo) + anim_chibi.py -> agente_1_rig_godot.glb.

Da Tripo ficam parado e morte, recortados. O resto é feito em anim_chibi.py.

    blender -b --factory-startup --python art_source/agente_1/converter_rig.py
"""

import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import anim_chibi  # noqa: E402

IMPORT = {"disable_bone_shape": True}
SOURCE_FPS = 24
SEAM_FRAMES = 10


def read_clip(rig, file_name, times):
    """Poses do clipe nos `times` (em quadros de 24 por segundo, com fração)."""
    old_objects, old_actions = set(bpy.data.objects), set(bpy.data.actions)
    path = os.path.join(HERE, "anim", file_name + ".glb")
    bpy.ops.import_scene.gltf(filepath=path, **IMPORT)
    action = (set(bpy.data.actions) - old_actions).pop()
    for extra in set(bpy.data.objects) - old_objects:
        bpy.data.objects.remove(extra)
    if rig.animation_data is None:
        rig.animation_data_create()
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    scale = bpy.context.scene.render.fps / SOURCE_FPS
    poses = []
    for time in times:
        frame = time * scale
        bpy.context.scene.frame_set(int(frame), subframe=frame - int(frame))
        poses.append(
            {
                b.name: [b.matrix_basis.to_translation(), b.matrix_basis.to_quaternion()]
                for b in rig.pose.bones
            }
        )
    rig.animation_data.action = None
    bpy.data.actions.remove(action)
    return poses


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


def load(body, pose):
    body.clear()
    for name, (place, turn) in pose.items():
        body.basis[name] = Matrix.LocRotScale(place, turn, None)
    body.cache = {}


def lowest(body, points):
    """Altura do ponto mais baixo da malha, por osso."""
    result = {}
    for name, group in points.items():
        move = body.at(name) @ body.rest[name].inverted()
        result[name] = min((move @ p).z for p in group)
    return result


def mesh_points(rig):
    """Vértices agrupados pelo osso que mais manda neles."""
    points = {}
    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        for vertex in obj.data.vertices:
            if vertex.groups:
                top = max(vertex.groups, key=lambda g: g.weight)
                name = obj.vertex_groups[top.group].name
                points.setdefault(name, []).append(obj.matrix_world @ vertex.co)
    return points


def on_floor(body, points, poses):
    """Sobe o pé que afunda: a perna dobra mais e o resto do corpo fica como está."""
    for pose in poses:
        load(body, pose)
        for side in ("L", "R"):
            parts = (side + "_Foot", side + "_ToeBase")
            turn = body.at(parts[0]).to_quaternion() @ body.rest[parts[0]].to_quaternion().inverted()
            toe = body.basis[parts[1]].copy()
            for _ in range(4):
                sink = min(lowest(body, {p: points[p] for p in parts}).values())
                if sink > -0.004:
                    break
                knee = body.head(side + "_Calf") - body.head(side + "_Thigh")
                target = body.head(parts[0]) + Vector((0, 0, -sink))
                body.reach(side + "_Thigh", side + "_Calf", parts[0], target, knee)
                body.orient(parts[0], turn)
                body.basis[parts[1]] = toe
                body.cache = {}
        pose.update(anim_chibi.snapshot(body))
        low = lowest(body, points)
        name = min(low, key=low.get)
        if low[name] < -0.004:
            pose["Hip"][0] = pose["Hip"][0] + body.base("Hip").to_3x3().inverted() @ Vector(
                (0, 0, -low[name])
            )


def write(rig, name, poses, step=1):
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    if rig.animation_data is None:
        rig.animation_data_create()
    rig.animation_data.action = action
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
        previous = None
        for index, pose in enumerate(poses):
            place, turn = pose[bone.name]
            if previous and previous.dot(turn) < 0:
                turn = -turn
            previous = turn
            bone.location, bone.rotation_quaternion = place, turn
            bone.keyframe_insert("location", frame=index * step)
            bone.keyframe_insert("rotation_quaternion", frame=index * step)
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for curve in bag.fcurves:
                    for key in curve.keyframe_points:
                        key.interpolation = "LINEAR"
    rig.animation_data.action = None
    print(f"ANIM {name}: {(len(poses) - 1) * step} quadros")


def death_times():
    """Cambaleia rápido, cai no ritmo original e assenta: 62 quadros, menos que a volta (90)."""
    return (
        [12 + 16 * i / 16 for i in range(16)]
        + [28 + 20 * i / 30 for i in range(30)]
        + [48 + 18 * i / 16 for i in range(17)]
    )


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = anim_chibi.FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "agente_1_rig.glb"), **IMPORT)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body, points = anim_chibi.Body(rig), mesh_points(rig)

# Quadros de 24/s; um a cada 5 quadros do jogo basta para movimento lento.
idle = read_clip(rig, "idle", range(0, 369, 2))
close_loop(idle)
on_floor(body, points, idle)
write(rig, "idle", idle, step=5)
death = read_clip(rig, "fall", death_times())
on_floor(body, points, death)
write(rig, "death", death)
for name, make in anim_chibi.MADE.items():
    write(rig, name, make(body))

for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "agente_1_rig_godot.glb"),
    export_format="GLB",
    export_animation_mode="ACTIONS",
    export_force_sampling=True,
    export_optimize_animation_size=True,
)
