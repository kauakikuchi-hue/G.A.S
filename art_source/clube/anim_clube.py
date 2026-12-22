"""O agente no clube: conversa, bebe, fuma, serve e toca. Gera levels/lobby/club_agent.glb.

As músicas têm 126 batidas por minuto; os músicos fazem laços de duas batidas (57 quadros).

    blender -b --factory-startup --python art_source/clube/anim_clube.py
"""

import math
import os
import sys

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(HERE, "..", "agente_1"))
sys.dont_write_bytecode = True
import anim_chibi as chibi  # noqa: E402

BAR = 57
LAP_D = ((0.105, 0.135, 0.345), (-0.25, 1, -0.25), (0, -0.2, -1), 0.35)
LAP_E = ((-0.105, 0.135, 0.345), (0.25, 1, -0.25), (0, -0.2, -1), 0.35)
SIT = chibi.pose(
    mundo=1.0, quadril=(0.0, -0.020, -0.035), bacia=(0, -4, 0), tronco=(0, 7, 0),
    mao_d=LAP_D, mao_e=LAP_E,
    pe_d=(0.085, 0.105, 0.078, -12), pe_e=(-0.085, 0.105, 0.078, 12),
    cotovelo_d=(0.8, -0.6, -0.4), cotovelo_e=(0.8, -0.6, -0.4),
)
STAND = chibi.pose(
    mundo=1.0, pe_d=(0.085, 0.0, 0.0, -14), pe_e=(-0.085, 0.01, 0.0, 14), tronco=(0, 5, 0),
    cotovelo_d=(0.8, -0.6, -0.4), cotovelo_e=(0.8, -0.6, -0.4),
)


def fist(d, f, c, fingers=(-0.2, 1, 0.05), palm=(-1, 0, 0), grip=0.85):
    return ((d, f, c), fingers, palm, grip)


def other(d, f, c, fingers=(0.2, 1, 0.05), palm=(1, 0, 0), grip=0.85):
    return ((d, f, c), fingers, palm, grip)


def loop(body, keys):
    """O último quadro repete o primeiro."""
    return chibi.frames(body, keys + [(keys[-1][0] + (keys[1][0] - keys[0][0]), keys[0][1], "suave")])


def sit_talk(body):
    a = {**SIT, "mao_d": fist(0.185, 0.175, 0.47, (0.1, 1, 0.45), (-0.5, 0, 1), 0.2),
         "cabeca": (10, 2, 0), "tronco": (6, 6, 0)}
    b = {**SIT, "mao_d": fist(0.215, 0.200, 0.42, (0.35, 1, 0.1), (-0.2, 0, 1), 0.15),
         "cabeca": (-8, 6, 3), "tronco": (-3, 9, 0)}
    c = {**SIT, "mao_d": fist(0.150, 0.215, 0.49, (-0.1, 1, 0.7), (-0.8, 0, 0.6), 0.45),
         "mao_e": other(-0.18, 0.18, 0.41, (0.1, 1, 0.2), (0.3, 0, 1), 0.2),
         "cabeca": (4, -4, -4), "tronco": (2, 4, 0)}
    return loop(body, [(0, SIT, ""), (26, a, "suave"), (48, b, "suave"), (66, a, "suave"),
                       (92, c, "suave"), (112, b, "suave"), (150, SIT, "suave")])


def sit_listen(body):
    nod = {**SIT, "cabeca": (12, 9, 0), "tronco": (4, 9, 0)}
    away = {**SIT, "cabeca": (-22, 0, 3), "tronco": (-5, 6, 1)}
    up = {**nod, "cabeca": (12, -2, 0)}
    return loop(body, [(0, SIT, ""), (40, up, "suave"), (54, nod, "suave"), (68, up, "suave"),
                       (84, nod, "suave"), (150, away, "suave"), (200, SIT, "suave")])


def sit_drink(body):
    hold = {**SIT, "mao_d": fist(0.135, 0.215, 0.425)}
    lift = {**hold, "mao_d": fist(0.055, 0.215, 0.565, (-0.5, 1, 0.1)), "cabeca": (0, 3, 0)}
    sip = {**hold, "mao_d": fist(0.045, 0.205, 0.600, (-0.6, 1, -0.15), (-1, 0, 0.45)),
           "cabeca": (0, -14, 0), "tronco": (0, 0, 0)}
    look = {**hold, "cabeca": (20, 2, 0), "tronco": (5, 6, 0)}
    return loop(body, [(0, hold, ""), (34, lift, "suave"), (52, sip, "suave"), (84, sip, "linear"),
                       (108, lift, "suave"), (136, hold, "suave"), (180, look, "suave"),
                       (230, hold, "suave")])


def sit_smoke(body):
    hold = {**SIT, "mao_d": fist(0.215, 0.175, 0.425, (0.05, 1, 0.55), (-1, 0, 0.2), 0.6),
            "tronco": (-4, 1, 0)}
    puff = {**hold, "mao_d": fist(0.065, 0.205, 0.600, (-0.6, 1, 0.45), (-1, -0.4, 0), 0.6),
            "cabeca": (-4, 2, 0)}
    out = {**hold, "cabeca": (8, -20, 0), "tronco": (2, -4, 0)}
    return loop(body, [(0, hold, ""), (40, puff, "suave"), (78, puff, "linear"),
                       (110, hold, "suave"), (128, out, "suave"), (166, out, "linear"),
                       (210, hold, "suave")])


def bartend(body):
    keys = []
    for i in range(9):
        a = math.tau * i / 8
        keys.append((i * 12, {
            **STAND,
            "mao_e": other(-0.075, 0.215, 0.445 + 0.006 * math.sin(a)),
            "mao_d": fist(0.035 + 0.022 * math.cos(a), 0.225, 0.500 + 0.020 * math.sin(a),
                          (-0.7, 1, -0.6), (-0.6, 0, -1), 0.5),
            "cabeca": (14 * math.sin(a / 2), 10, 0), "tronco": (2 * math.cos(a), 7, 1.5 * math.sin(a)),
        }, "linear"))
    return chibi.frames(body, keys)


def beat(body, make, steps):
    """Laço de duas batidas a partir de uma função de 0 a 1."""
    keys = [(round(BAR * i / steps), make(i / steps), "suave") for i in range(steps + 1)]
    return chibi.frames(body, keys)


def piano(body):
    def make(t):
        hit = [0.0, 0.034]
        n = round(t * 8) % 8
        d, e = n in (0, 3, 5, 6), n in (0, 2, 4, 6)
        flat = (0, -0.25, -1)
        return {
            **SIT,
            "mao_d": ((0.13 + 0.03 * (n % 3), 0.245, 0.448 + hit[not d]), (0, 1, -0.25), flat, 0.3),
            "mao_e": ((-0.13 - 0.02 * (n % 2), 0.245, 0.448 + hit[not e]), (0, 1, -0.25), flat, 0.3),
            "cabeca": (7 * math.sin(math.tau * t), 9 + 5 * math.cos(2 * math.tau * t), 0),
            "tronco": (3 * math.sin(math.tau * t), 9, 3 * math.sin(math.tau * t)),
        }
    return beat(body, make, 8)


def bass(body):
    def make(t):
        pull = 0.018 * math.cos(2 * math.tau * t)
        slide = 0.025 * math.sin(math.tau * t)
        return {
            **STAND,
            "mao_d": fist(0.045 + pull, 0.205, 0.375, (-1, 0.75, -0.25), (-0.4, -1, 0), 0.45),
            "mao_e": other(-0.125, 0.195, 0.600 + slide, (0.6, 1, 0.35), (1, -0.8, 0), 0.7),
            "cabeca": (-10, 6 + 6 * math.cos(2 * math.tau * t), 3), "tronco": (-5, 6, 2.5 * math.sin(math.tau * t)),
            "quadril": (0.008 * math.sin(math.tau * t), 0, -0.032 - 0.008 * math.cos(2 * math.tau * t)),
        }
    return beat(body, make, 8)


def drums(body):
    def make(t):
        n = round(t * 6) % 6
        ride = 0.0 if n in (0, 2, 3, 5) else 0.045
        snare = 0.0 if n in (3,) else 0.055 if n in (2,) else 0.028
        return {
            **SIT,
            "mao_d": fist(0.215, 0.175, 0.470 + ride, (0.35, 1, 0.1 + ride * 7)),
            "mao_e": other(-0.105, 0.195, 0.405 + snare, (0.25, 1, -0.15 + snare * 8)),
            "cabeca": (-12, 5 + 6 * math.cos(2 * math.tau * t), 0), "tronco": (-4, 7, 2 * math.sin(math.tau * t)),
        }
    return beat(body, make, 6)


def sax(body):
    def make(t):
        sway = math.sin(math.tau * t)
        return {
            **STAND,
            "mundo": 0.0,
            "mao_d": fist(0.055, 0.180, 0.335, (-0.8, 1, -0.1), (-0.7, -0.7, 0), 0.6),
            "mao_e": other(-0.045, 0.190, 0.440, (0.8, 1, 0.1), (0.7, -0.7, 0), 0.6),
            "cabeca": (4 * sway, 6 - 9 * abs(sway), 0), "tronco": (4 * sway, 2 - 9 * abs(sway), 3 * sway),
            "quadril": (0.006 * sway, 0, -0.030 - 0.010 * abs(math.cos(math.tau * t))),
        }
    return beat(body, make, 8)


def cheer_of(base, jump):
    def make(body):
        up = {**base, "mao_d": fist(0.185, 0.085, 0.700, (0.2, 0.2, 1), (-0.3, 1, 0), 1.0),
              "mao_e": other(-0.185, 0.085, 0.700, (-0.2, 0.2, 1), (0.3, 1, 0), 1.0),
              "cabeca": (0, -10, 0), "tronco": (0, -3, 0)}
        q = up["quadril"]
        low = {**up, "quadril": (q[0], q[1], q[2] - 0.022 * jump), "tronco": (0, 6, 0),
               "mao_d": fist(0.205, 0.120, 0.620, (0.2, 0.3, 1), (-0.3, 1, 0), 1.0),
               "mao_e": other(-0.205, 0.120, 0.620, (-0.2, 0.3, 1), (0.3, 1, 0), 1.0)}
        return loop(body, [(0, low, ""), (12, up, "sai"), (24, low, "entra")][:2])
    return make


MADE = {
    "sit_talk": sit_talk, "sit_listen": sit_listen, "sit_drink": sit_drink, "sit_smoke": sit_smoke,
    "bartend": bartend, "piano": piano, "bass": bass, "drums": drums, "sax": sax,
    "sit_cheer": cheer_of(SIT, 0), "cheer": cheer_of(STAND, 1),
}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = chibi.FPS
bpy.ops.import_scene.gltf(
    filepath=os.path.join(ROOT, "agents", "agent_1", "agent_1.glb"), disable_bone_shape=True
)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
rig.animation_data_clear()
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
body = chibi.Body(rig)
for name, make in MADE.items():
    chibi.write(rig, name, make(body))
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix()
if "--teste" not in sys.argv:
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(ROOT, "levels", "lobby", "club_agent.glb"),
        export_format="GLB", export_image_format="JPEG", export_image_quality=90,
        export_animation_mode="ACTIONS", export_force_sampling=True,
        export_optimize_animation_size=True,
    )
