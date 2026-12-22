"""Animações dos monstros, vilões e heróis, feitas por código (60 quadros/s).

Bípedes usam o esqueleto de 78 ossos da Tripo; os de muitas patas, qualquer esqueleto com
correntes "k_Lado_Limb_i". Direções: d = direita, f = frente, c = cima. Medidas dos pés e do
quadril em pernas; das mãos, em braços a partir do ombro (d = para fora).
Golpes têm sempre o mesmo formato: 0 a 60 preparação, 60 a 66 impacto, 66 a 126 volta.
"""

import math
import os
import re
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "agente_1"))
sys.dont_write_bytecode = True
from anim_chibi import Body, mix, turn, world  # noqa: E402

READY, HIT, END = 60, 66, 126
SOFT = lambda t: t * t * (3 - 2 * t)  # noqa: E731
FAST = lambda t: 1 - (1 - t) ** 3  # noqa: E731


def snapshot(body):
    return {n: [m.to_translation(), m.to_quaternion()] for n, m in body.basis.items()}


def merged(base, **changes):
    result = dict(base)
    result.update(changes)
    return result


def blend(keys, frame, loop=0):
    """Pose no quadro, entre chaves (quadro, pose, curva)."""
    if loop:
        keys = keys + [(loop, keys[0][1], SOFT)]
    for (fa, a, _), (fb, b, ease) in zip(keys, keys[1:]):
        if frame <= fb:
            t = ease(max(frame - fa, 0) / (fb - fa))
            return {k: mix(a[k], b[k], t) for k in a}
    return keys[-1][1]


# ---------------------------------------------------------------- bípedes

STAND = dict(
    hip=(0.0, 0.0, -0.04), hips=(0, 0, 0), spine=(0, 0, 0), head=(0, 0, 0),
    arm_l=(0.35, 0.1, -0.88), arm_r=(0.35, 0.1, -0.88), pole_l=(0.6, -1, 0), pole_r=(0.6, -1, 0),
    foot_l=(0, 0, 0), foot_r=(0, 0, 0), toe_l=0.0, toe_r=0.0, curl=0.35,
)


def mesh_points(rig):
    """Vértices agrupados pelo osso que mais manda neles."""
    points = {}
    for obj in bpy.data.objects:
        if obj.type != "MESH" or obj.parent != rig:
            continue
        for vertex in obj.data.vertices:
            if vertex.groups:
                top = max(vertex.groups, key=lambda g: g.weight)
                name = obj.vertex_groups[top.group].name
                points.setdefault(name, []).append(obj.matrix_world @ vertex.co)
    return points


def lift(body, points, bone, slack=0.008):
    """Sobe o corpo inteiro o quanto ele estiver enterrado."""
    low = 0.0
    for name, group in points.items():
        if body.head(name).z < 0.35:
            move = body.at(name) @ body.rest[name].inverted()
            low = min(low, min((move @ p).z for p in group))
    if low < -slack:
        body.shift(bone, Vector((0, 0, -low - slack)))


class Biped:
    def __init__(self, rig, style):
        self.body = Body(rig)
        self.points = mesh_points(rig)
        b = self.body
        self.leg = (b.head("L_Thigh") - b.head("L_Foot")).length
        self.arm = (b.head("L_Upperarm") - b.head("L_Hand")).length
        self.feet = {s: b.head(s + "_Foot") for s in "LR"}
        self.toes = (b.head("L_Foot") - b.head("L_ToeBase")).length * 1.6
        tips = [b.head(n) for n in b.rest if re.match(r"L_(Mid|Index)3", n)]
        self.claw = max([(t - b.head("L_Hand")).length for t in tips] or [0.03]) * 1.15
        self.base = merged(STAND, **style.get("base", {}))
        self.style = style
        self.fingers = [n for n in b.rest if re.search(r"_(Index|Mid|Ring|Pinky)\d", n)]

    def apply(self, p):
        b = self.body
        b.clear()
        b.shift("Hip", world(*p["hip"]) * self.leg)
        b.spin("Hip", turn(*p["hips"]))
        part = tuple(x / 3 for x in p["spine"])
        for bone in ("Waist", "Spine01", "Spine02"):
            b.spin(bone, turn(*part))
        half = tuple(x / 2 for x in p["head"])
        for bone in ("NeckTwist01", "Head"):
            b.spin(bone, turn(*half))
        for side, sign in (("L", -1), ("R", 1)):
            low = side.lower()
            d, f, c = p["foot_" + low]
            target = self.feet[side] + world(sign * d, f, c) * self.leg
            target.z += self.toes * math.sin(math.radians(max(p["toe_" + low], 0)))
            knee = world(sign * 0.12, 1, 0)
            b.reach(side + "_Thigh", side + "_Calf", side + "_Foot", target, knee)
            b.orient(side + "_Foot", turn(0, p["toe_" + low], 0))
            # O tronco leva o braço junto; o alvo é medido no peito, só com o giro dele.
            yaw = turn(p["hips"][0] + p["spine"][0], 0, 0)
            d, f, c = p["arm_" + low]
            hand = b.head(side + "_Upperarm") + yaw @ world(sign * d, f, c) * self.arm
            hand.z = max(hand.z, self.claw)
            d, f, c = p["pole_" + low]
            b.reach(
                side + "_Upperarm", side + "_Forearm", side + "_Hand",
                hand, yaw @ world(sign * d, f, c),
            )
        for name in self.fingers:
            side = name[0]
            fore = b.head(side + "_Hand") - b.head(side + "_Forearm")
            axis = fore.cross(Vector((0, 0, -1)))
            if axis.length > 0.001 and name[-1] == "1":
                b.spin(name, Quaternion(axis.normalized(), p["curl"] * 0.7))
        lift(b, self.points, "Hip")
        return snapshot(b)

    def keys(self, keys, frames, loop=False):
        return [self.apply(blend(keys, f, frames if loop else 0)) for f in range(frames + 1)]

    def clips(self):
        base, s = self.base, self.style
        lean = base["spine"][1]
        out = {}
        out["idle"] = self.keys(
            [
                (0, base, SOFT),
                (55, merged(base, spine=(0, lean + 4, 2), head=(6, base["head"][1] - 5, 0),
                            hip=(0.03, 0, base["hip"][2] - 0.03)), SOFT),
            ], 110, True)
        out["sleep"] = self.keys(
            [
                (0, merged(base, spine=(0, lean + 22, 0), head=(0, 32, 0),
                           hip=(0, 0, base["hip"][2] - 0.12)), SOFT),
                (70, merged(base, spine=(0, lean + 27, 0), head=(0, 36, 0),
                            hip=(0, 0, base["hip"][2] - 0.14)), SOFT),
            ], 140, True)
        out["walk"], self.walk_speed = self.walk()
        up, down = s["slam"]
        rest = merged(base)
        out["slam"] = self.keys(
            [(0, rest, SOFT), (42, up, SOFT), (READY, up, SOFT), (READY + 3, down, FAST),
             (HIT + 14, down, SOFT), (END, rest, SOFT)], END)
        crouch = merged(
            base, hip=(0, -0.22, base["hip"][2] - 0.28), hips=(0, 12, 0), spine=(0, lean + 28, 0),
            head=(0, -34, 0), arm_l=(0.45, -0.55, -0.55), arm_r=(0.45, -0.55, -0.55),
            foot_l=(0.12, 0.3, 0), foot_r=(0.12, -0.5, 0), toe_r=28.0, curl=0.9)
        rush = merged(
            crouch, hip=(0, 0.16, base["hip"][2] - 0.16), hips=(0, 22, 0), spine=(0, lean + 18, 0),
            head=(0, -30, 0), arm_l=(0.3, 0.75, -0.35), arm_r=(0.3, 0.75, -0.35),
            foot_l=(0.05, 0.55, 0.02), foot_r=(0.05, -0.75, 0.12), toe_r=45.0, curl=0.2)
        claw = merged(
            rush, arm_l=(0.12, 0.95, 0.1), arm_r=(0.12, 0.95, 0.1), curl=0.0,
            hip=(0, 0.2, base["hip"][2] - 0.02))
        for name, strike in (("lunge", rush), ("pounce", claw)):
            out[name] = self.keys(
                [(0, rest, SOFT), (40, crouch, SOFT), (READY, crouch, SOFT),
                 (READY + 5, strike, FAST), (HIT + 12, strike, SOFT), (END, rest, SOFT)], END)
        reach_ = merged(
            base, spine=(0, lean - 8, 0), head=(0, -12, 0), arm_l=(0.7, 0.45, 0.45),
            arm_r=(0.7, 0.45, 0.45), curl=-0.1)
        cast = merged(
            base, hip=(0, 0.12, base["hip"][2] - 0.08), spine=(0, lean + 12, 0),
            arm_l=(0.15, 0.95, 0.05), arm_r=(0.15, 0.95, 0.05), foot_l=(0, 0.3, 0),
            foot_r=(0, -0.3, 0), curl=0.0)
        out["cast"] = self.keys(
            [(0, rest, SOFT), (40, reach_, SOFT), (READY, reach_, SOFT), (READY + 4, cast, FAST),
             (HIT + 14, cast, SOFT), (END, rest, SOFT)], END)
        back = merged(
            base, hip=(0, -0.18, base["hip"][2] - 0.1), spine=(14, lean - 26, 8),
            head=(-10, -22, 8), arm_l=(0.75, 0.35, -0.1), arm_r=(0.7, 0.2, -0.45),
            foot_r=(0.05, -0.4, 0), toe_r=18.0, curl=0.0)
        dizzy = merged(back, spine=(-8, lean - 12, -8), head=(12, 10, -10))
        out["hurt"] = self.keys(
            [(0, back, SOFT), (14, dizzy, SOFT)], 28, True)
        kneel = merged(
            base, hip=(0, -0.05, -0.56), spine=(0, 34, 0), head=(0, 26, 0),
            arm_l=(0.3, 0.45, -0.8), arm_r=(0.3, 0.45, -0.8), foot_l=(0.12, 0.2, 0),
            foot_r=(0.12, -0.55, 0.05), toe_r=70.0)
        out["kneel"] = self.keys(
            [(0, kneel, SOFT), (30, merged(kneel, spine=(0, 39, 3)), SOFT)], 60, True)
        roar = merged(
            base, hip=(0, 0.02, base["hip"][2] - 0.1), spine=(0, lean - 24, 0), head=(0, -30, 0),
            arm_l=(0.85, 0.25, 0.1), arm_r=(0.85, 0.25, 0.1), foot_l=(0.15, 0.1, 0),
            foot_r=(0.15, -0.1, 0), curl=-0.1)
        out["roar"] = self.keys(
            [(0, roar, SOFT), (5, merged(roar, spine=(3, lean - 28, 0), head=(5, -34, 0)), SOFT)],
            10, True)
        fall = merged(
            back, hip=(0, -0.7, -0.45), hips=(0, -48, 0), spine=(8, -14, 0), head=(0, 10, 0),
            foot_l=(0.1, 0.1, 0.1), foot_r=(0.15, -0.1, 0.0), toe_l=-30.0, toe_r=-10.0)
        flat = merged(
            fall, hip=(0, -1.0, -0.86), hips=(6, -84, 0), spine=(4, 2, 0), head=(12, 8, 0),
            arm_l=(0.85, 0.1, -0.1), arm_r=(0.8, -0.1, 0.35), foot_l=(0.2, 0.2, 0.08),
            foot_r=(0.25, 0.0, 0.05), toe_l=-60.0, toe_r=-55.0)
        out["death"] = self.keys(
            [(0, back, SOFT), (14, fall, lambda t: t * t), (24, flat, lambda t: t * t),
             (28, merged(flat, hip=(0, -1.0, -0.82)), FAST), (34, flat, SOFT)], 34)
        for name, make in s.get("extra", {}).items():
            keys, frames, loop = make(self)
            out[name] = self.keys(keys, frames, loop)
        if s.get("hero"):
            out["run"] = out["walk"]
            out = {k: v for k, v in out.items() if k in ("idle", "run") or k in s["extra"]}
        return out

    def walk(self):
        """Passo com o pé preso no chão enquanto apoia. Devolve também a velocidade."""
        s = self.style
        frames, stride = s.get("walk_frames", 44), s.get("stride", 0.62)
        lift, bob, swing = s.get("lift", 0.26), s.get("bob", 0.05), s.get("swing", 0.4)
        base = merged(self.base, **s.get("walk_base", {}))
        stance = 0.56
        poses = []

        def foot(phase):
            phase %= 1.0
            if phase < stance:
                return (stride * (0.5 - phase / stance), 0.0, 0.0)
            t = (phase - stance) / (1 - stance)
            return (-stride * 0.5 + stride * SOFT(t), lift * math.sin(math.pi * t),
                    30 * math.sin(math.pi * min(t * 1.6, 1.0)) * (1 - t))

        for i in range(frames + 1):
            phase = i / frames
            p = dict(base)
            wave = math.sin(math.tau * phase)
            for low, shift in (("l", 0.0), ("r", 0.5)):
                f, c, toe = foot(phase + shift)
                d = base["foot_" + low][0]
                p["foot_" + low], p["toe_" + low] = (d, f, c), toe
                d, f0, c0 = base["arm_" + low]
                sign = 1 if low == "l" else -1
                go = swing * math.cos(math.tau * phase) * sign
                p["arm_" + low] = (d, f0 - go, c0 + 0.12 * abs(go))
            h = base["hip"]
            p["hip"] = (h[0] + 0.05 * wave, h[1], h[2] - bob * math.cos(2 * math.tau * phase) - bob)
            sp = base["spine"]
            p["spine"] = (sp[0] + 7 * math.cos(math.tau * phase), sp[1], sp[2] + 4 * wave)
            p["hips"] = (-6 * math.cos(math.tau * phase), base["hips"][1], -3 * wave)
            poses.append(self.apply(p))
        speed = stride * self.leg / (stance * frames / 60.0)
        return poses, speed


# ---------------------------------------------------------------- muitas patas


class Crawler:
    """Corpo que se move e patas que ficam onde pisaram."""

    REST = dict(move=(0, 0, 0), rot=(0, 0, 0), head=(0, 0, 0), raise_=0.0)

    def __init__(self, rig, style):
        self.body = b = Body(rig)
        self.style = style
        self.points = mesh_points(rig)
        chains = {}
        for name in b.rest:
            found = re.match(r"tripo::(\d+)_(Left|Right)_Limb_(\d+)$", name)
            if found:
                key = found.group(1) + found.group(2)
                chains.setdefault(key, []).append((int(found.group(3)), name))
        self.legs = [[n for _, n in sorted(c)] for c in chains.values()]
        self.legs = [c for c in self.legs if len(c) > 1 and b.head(c[-1]).z < style["floor"]]
        inside = {n for c in self.legs for n in c}
        self.toes = [
            (n, c) for c in self.legs for n in b.rest
            if n not in inside and b.parent[n] in c[1:]
        ]
        self.root = next(n for n in b.rest if b.parent[n] is None)
        self.heads = [n for n in b.rest if "Head" in n]
        self.size = max(b.head(c[-1]).length for c in self.legs)
        self.middle = b.head(style.get("pivot", self.root))
        self.middle.z = max(b.head(c[0]).z for c in self.legs)
        # Ordem em volta do corpo: patas vizinhas nunca saem do chão juntas.
        self.legs.sort(key=lambda c: math.atan2(b.head(c[-1]).x, b.head(c[-1]).y))

    def apply(self, p, steps=None):
        b = self.body
        b.clear()
        spots = [b.head(c[-1]) for c in self.legs]
        place = Matrix.Translation(self.middle + world(*p["move"]) * self.size)
        spin = turn(*p["rot"]).to_matrix().to_4x4()
        b.put(self.root, place @ spin @ Matrix.Translation(-self.middle) @ b.at(self.root))
        for name in self.heads[:1]:
            b.spin(name, turn(*p["head"]))
        for i, chain in enumerate(self.legs):
            target = spots[i].copy()
            if steps:
                target += world(*steps[i]) * self.size
            front = -spots[i].y / self.size
            if p["raise_"] and front > self.style.get("front", 0.25):
                side = 1 if spots[i].x < 0 else -1
                target += world(side * -0.1, 0.35, 1.0) * self.size * p["raise_"]
            self.bend(chain, target)
            b.orient(chain[-1], turn())
            for toe, owner in self.toes:
                if owner is chain:
                    b.orient(toe, turn())
        lift(b, self.points, self.root)
        return snapshot(b)

    def bend(self, chain, target):
        """Dobra a pata até o alvo sem deixar nenhuma junta descer perto do chão."""
        b = self.body
        spots = [b.head(n) for n in chain]
        sizes = [(y - x).length for x, y in zip(spots, spots[1:])]
        floors = [min(b.rest[n].translation.z * 0.75, 0.16) for n in chain]
        root = spots[0].copy()
        for _ in range(24):
            spots[-1] = target.copy()
            for i in range(len(spots) - 2, -1, -1):
                way = (spots[i] - spots[i + 1]).normalized()
                spots[i] = spots[i + 1] + way * sizes[i]
                spots[i].z = max(spots[i].z, floors[i])
            spots[0] = root.copy()
            for i in range(len(spots) - 1):
                way = (spots[i + 1] - spots[i]).normalized()
                spots[i + 1] = spots[i] + way * sizes[i]
        for bone, tip, spot in zip(chain, chain[1:], spots[1:]):
            b.aim(bone, tip, spot)

    def keys(self, keys, frames, loop=False):
        return [self.apply(blend(keys, f, frames if loop else 0)) for f in range(frames + 1)]

    def clips(self):
        rest, out = self.REST, {}
        q = lambda **k: merged(rest, **k)  # noqa: E731
        out["idle"] = self.keys(
            [(0, rest, SOFT), (45, q(move=(0.02, 0, -0.06), rot=(2, 2, 0), head=(6, 4, 0)), SOFT)],
            90, True)
        out["sleep"] = self.keys(
            [(0, q(move=(0, 0, -0.22), head=(0, 14, 0)), SOFT),
             (60, q(move=(0, 0, -0.26), head=(0, 17, 0)), SOFT)], 120, True)
        out["walk"], self.walk_speed = self.walk()
        low = q(move=(0, -0.26, -0.2), rot=(0, -9, 0), head=(0, 12, 0))
        dash = q(move=(0, 0.3, -0.08), rot=(0, 12, 0), head=(0, -8, 0))
        high = q(move=(0, -0.12, 0.12), rot=(0, -26, 0), head=(0, -14, 0), raise_=0.6)
        smash = q(move=(0, 0.16, -0.24), rot=(0, 13, 0), head=(0, 10, 0))
        aim = q(move=(0, -0.08, -0.1), rot=(0, -8, 0), head=(0, -4, 0))
        kick = q(move=(0, -0.3, 0.02), rot=(0, -20, 0), head=(0, -8, 0))
        for name, ready, strike in (
            ("lunge", low, dash), ("pounce", low, dash), ("slam", high, smash),
            ("cast", aim, kick),
        ):
            out[name] = self.keys(
                [(0, rest, SOFT), (40, ready, SOFT), (READY, ready, SOFT),
                 (READY + 4, strike, FAST), (HIT + 12, strike, SOFT), (END, rest, SOFT)], END)
        out["hurt"] = self.keys(
            [(0, q(move=(0.05, -0.2, -0.05), rot=(8, -10, 8)), SOFT),
             (12, q(move=(-0.05, -0.18, -0.1), rot=(-8, -6, -8)), SOFT)], 24, True)
        out["kneel"] = self.keys(
            [(0, q(move=(0, 0, -0.3), rot=(0, 8, 0), head=(0, 18, 0)), SOFT),
             (30, q(move=(0, 0, -0.34), rot=(0, 9, 3), head=(0, 20, 0)), SOFT)], 60, True)
        out["roar"] = self.keys(
            [(0, q(move=(0, -0.05, 0.06), rot=(0, -20, 0), head=(0, -18, 0), raise_=0.25), SOFT),
             (5, q(move=(0, -0.05, 0.08), rot=(3, -23, 0), head=(4, -22, 0), raise_=0.25), SOFT)],
            10, True)
        out["death"] = self.keys(
            [(0, q(move=(0, -0.15, 0.08), rot=(0, -12, 6)), SOFT),
             (18, q(move=(0.12, 0, -0.62), rot=(14, 10, 30), head=(0, 20, 0)), lambda t: t * t),
             (24, q(move=(0.12, 0, -0.56), rot=(14, 8, 26), head=(0, 16, 0)), FAST),
             (34, q(move=(0.12, 0, -0.62), rot=(14, 10, 30), head=(0, 22, 0)), SOFT)], 34)
        return out

    def walk(self):
        s = self.style
        frames, stride, lift = s.get("walk_frames", 32), s.get("stride", 0.34), s.get("lift", 0.16)
        stance, count = 0.55, len(self.legs)
        poses = []
        for i in range(frames + 1):
            phase = i / frames
            steps = []
            for leg in range(count):
                at = (phase + (leg % 2) * 0.5 + 0.06 * (leg // 2)) % 1.0
                if at < stance:
                    steps.append((0, stride * (0.5 - at / stance), 0))
                else:
                    t = (at - stance) / (1 - stance)
                    steps.append((0, stride * (SOFT(t) - 0.5), lift * math.sin(math.pi * t)))
            wave = math.sin(math.tau * phase)
            p = merged(
                self.REST, move=(0.02 * wave, 0, -0.03 + 0.03 * math.cos(2 * math.tau * phase)),
                rot=(3 * wave, 2 * math.cos(2 * math.tau * phase), 3 * wave), head=(-4 * wave, 0, 0))
            poses.append(self.apply(p, steps))
        return poses, stride * self.size / (stance * frames / 60.0)


# ---------------------------------------------------------------- gravação


def write(rig, name, poses):
    """Uma ação por animação, só com giros, mais a posição da raiz e do quadril."""
    action = bpy.data.actions.new(name)
    if rig.animation_data is None:
        rig.animation_data_create()
    rig.animation_data.action = action
    last = {}
    for frame, pose in enumerate(poses):
        for bone, (place, spin) in pose.items():
            target = rig.pose.bones[bone]
            if bone in last and last[bone].dot(spin) < 0:
                spin = -spin
            last[bone] = spin
            target.rotation_mode = "QUATERNION"
            target.rotation_quaternion = spin
            target.keyframe_insert("rotation_quaternion", frame=frame)
            if rig.data.bones[bone].parent is None or bone == "Hip":
                target.location = place
                target.keyframe_insert("location", frame=frame)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)
    rig.animation_data.action = None
