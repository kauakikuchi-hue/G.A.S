"""Corpo dos heróis: cada parte tem o seu peso, o seu atraso e o seu balanço.

Em `herois.py` as chaves dizem só as poses. O resto sai daqui:
- a curva passa pelas poses sem parar em cada uma;
- o quadril puxa, e tronco, cabeça e braço solto vêm atrás (`LEAD`);
- cada parte é uma mola: passa do ponto e assenta (`SPRING`);
- a mão arrasta atrás do antebraço, e o ombro sobe com o braço;
- pé no chão não desliza, e quem muda de lugar dá um passo;
- mão no chão encosta de verdade: ela fica parada e o corpo se abaixa até alcançar;
- quem segura uma pose continua respirando e passando o peso de um pé para o outro.

Medidas: pés e quadril em pernas, mãos em braços a partir do ombro (d = para fora, f = frente,
c = cima). Giros em graus: giro + vira à esquerda, inclina + vai à frente, tomba + vai à direita.
"""

import math

import andar
import bpy
from anim_chibi import FINGERS, turn, world
from anim_monstro import SOFT, Biped, lift, snapshot
from mathutils import Quaternion, Vector

SIDES = (("L", "l", -1), ("R", "r", 1))
LOOSE_HAND = (0.35, 0.0, 0.0)
REST = dict(
    hip=(0.0, 0.0, -0.05), hips=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0),
    sh_l=(0, 0), sh_r=(0, 0), arm_l=(0.3, 0.1, -0.9), arm_r=(0.3, 0.1, -0.9),
    pole_l=(0.7, -1, 0), pole_r=(0.7, -1, 0), palm_l=(-1, -0.25, 0), palm_r=(-1, -0.25, 0),
    # fecho da mão, indicador esticado e polegar para cima, de 0 a 1
    grip_l=LOOSE_HAND, grip_r=LOOSE_HAND, bend_l=(0,), bend_r=(0,),
    foot_l=(0.05, 0, 0), foot_r=(0.05, 0, 0), turn_l=(14,), turn_r=(-14,),
    toe_l=(0,), toe_r=(0,), knee_l=(0.1, 0), knee_r=(0.1, 0), whirl=(0,),
    # 0 = a mão fica onde está quando o peito inclina; 1 = vai junto com ele (braços cruzados)
    tie=(0,),
    # 1 = a mão está apoiada no chão: punho fechado de nó, mão aberta de palma
    plant_l=(0,), plant_r=(0,),
)

## Quadros que cada parte sai antes (+) ou depois (-) da pose.
LEAD = dict(
    hip=2.0, hips=3.0, spine_a=2.4, spine_b=1.4, spine_c=0.4, chest=0.2, neck=-0.8, head=-2.2,
    sh_l=0.8, sh_r=0.8, grip_l=-1.5, grip_r=-1.5)
## Frequência em Hz e quanto a mola freia: abaixo de 1 ela passa do ponto e volta.
SPRING = dict(
    hip=(7.0, 0.62), hips=(8.0, 0.6), spine_a=(8.0, 0.58), spine_b=(7.0, 0.54),
    spine_c=(6.2, 0.5), chest=(6.0, 0.5), neck=(5.6, 0.5), head=(5.0, 0.46), sh_l=(6.0, 0.5),
    sh_r=(6.0, 0.5), arm_l=(5.4, 0.46), arm_r=(5.4, 0.46), pole_l=(5.0, 0.7), pole_r=(5.0, 0.7),
    palm_l=(5.0, 0.8), palm_r=(5.0, 0.8), grip_l=(9.0, 0.8), grip_r=(9.0, 0.8),
    bend_l=(5.0, 0.5), bend_r=(5.0, 0.5), whirl=(9.0, 0.8))
FEET = ("foot_l", "foot_r", "turn_l", "turn_r", "toe_l", "toe_r")
SPLIT = dict(spine_a="spine", spine_b="spine", spine_c="spine", neck="head")
STEPS = 4
## Quanto da perna pode esticar antes de o quadril ter que baixar.
STRAIGHT = 0.985
## Quanto da perna o corpo desce, no máximo, para a mão chegar ao chão. O resto é da pose.
STOOP = 0.2
## Quadros em que a mão que bate no chão ainda escorrega antes de firmar.
SKID = 9
BREATH = 105.0


def pose(base, **changes):
    done = dict(base)
    for name, value in changes.items():
        done[name] = tuple(value) if isinstance(value, (tuple, list)) else (value,)
    return done


def flip(p):
    """A mesma pose no espelho."""
    done = {}
    for name, value in p.items():
        if name[-2:] in ("_l", "_r"):
            other = name[:-1] + ("r" if name[-1] == "l" else "l")
            done[other] = tuple(-v for v in value) if name.startswith("turn") else value
        elif name == "hip":
            done[name] = (-value[0], value[1], value[2])
        elif name in ("hips", "spine", "chest", "head"):
            done[name] = (-value[0], value[1], -value[2])
        elif name == "tie":
            done[name] = value
        else:
            done[name] = tuple(-v for v in value)
    return done


def slopes(times, values):
    """Inclinação em cada chave: passa por ela sem parar e sem inventar altura."""
    result = [0.0] * len(times)
    for i in range(1, len(times) - 1):
        before = (values[i] - values[i - 1]) / (times[i] - times[i - 1])
        after = (values[i + 1] - values[i]) / (times[i + 1] - times[i])
        if before * after > 0:
            result[i] = 2 * before * after / (before + after)
    return result


class Track:
    """O caminho de uma parte do corpo entre as chaves."""

    def __init__(self, keys, name, frames, loop):
        times = [k[0] for k in keys]
        values = [k[1][name] for k in keys]
        if loop:
            times = [t - frames for t in times] + times + [t + frames for t in times]
            values = values * 3
        self.times, self.values = times, values
        self.ways = [slopes(times, [v[i] for v in values]) for i in range(len(values[0]))]

    def spot(self, t):
        last = len(self.times) - 1
        i = 0
        while i < last - 1 and t > self.times[i + 1]:
            i += 1
        return i

    def at(self, t):
        t = min(max(t, self.times[0]), self.times[-1])
        if len(self.times) == 1:
            return self.values[0]
        i = self.spot(t)
        span = self.times[i + 1] - self.times[i]
        u = (t - self.times[i]) / span
        u2, u3 = u * u, u * u * u
        a, b = self.values[i], self.values[i + 1]
        return tuple(
            a[k] * (2 * u3 - 3 * u2 + 1) + b[k] * (3 * u2 - 2 * u3)
            + span * (way[i] * (u3 - 2 * u2 + u) + way[i + 1] * (u3 - u2))
            for k, way in enumerate(self.ways))

    def step(self, t):
        """Pé: parado entre as chaves iguais; entre duas diferentes, levanta e pisa."""
        t = min(max(t, self.times[0]), self.times[-1])
        i = self.spot(t)
        a, b = self.values[i], self.values[i + 1]
        u = (t - self.times[i]) / (self.times[i + 1] - self.times[i])
        s = SOFT(u)
        spot = [x + (y - x) * s for x, y in zip(a, b)]
        if len(spot) == 3 and a[2] < 0.03 and b[2] < 0.03:
            far = math.hypot(a[0] - b[0], a[1] - b[1])
            if far > 0.05:
                spot[2] += min(0.04 + 0.22 * far, 0.2) * math.sin(math.pi * u)
        return tuple(spot)


def spring(values, freq, damp, loop):
    """Persegue os valores como uma mola. Em ciclo, roda três voltas para fechar sem salto."""
    pull, brake = (math.tau * freq) ** 2, 2 * damp * math.tau * freq
    span = 1.0 / andar.FPS / STEPS
    place, speed = list(values[0]), [0.0] * len(values[0])
    row = values[:-1] if loop else values
    for lap in range(3 if loop else 1):
        done = []
        for goal in row:
            for _ in range(STEPS):
                for k, want in enumerate(goal):
                    speed[k] += (pull * (want - place[k]) - brake * speed[k]) * span
                    place[k] += speed[k] * span
            done.append(tuple(place))
    if loop:
        done.append(done[0])
    else:
        done[0] = tuple(values[0])
    return done


class Hero(Biped):
    """`style["body"]`: `spring` e `damp` multiplicam as molas, `late` o atraso, `breath` o fôlego e
    `sway` o balanço de um pé para o outro."""

    def __init__(self, rig, style):
        super().__init__(rig, style)
        nature = dict(spring=1.0, damp=1.0, late=1.0, breath=1.0, sway=1.0, shoulder=1.0)
        self.nature = {**nature, **style.get("body", {})}
        self.catch = None
        # 0 = o pé obedece ao chão; 1 = no ar, vai junto com o quadril; None = pela altura dele.
        self.ride = None
        self.splay = (self.feet["L"].x - self.body.head("L_Thigh").x) / self.leg
        self.palms = {side: list(self.palm_of(rig, side)) for side in "LR"}

    @staticmethod
    def palm_of(rig, side):
        """Os vértices da mão, cada um com os ossos que mandam nele."""
        parts = tuple(f"{side}_{name}" for name in ("Hand", "Thumb", *FINGERS))
        for obj in bpy.data.objects:
            if obj.type != "MESH" or obj.parent != rig:
                continue
            names = [group.name for group in obj.vertex_groups]
            for vertex in obj.data.vertices:
                rows = [(names[g.group], g.weight) for g in vertex.groups if g.weight > 0.01]
                if rows and max(rows, key=lambda row: row[1])[0].startswith(parts):
                    total = sum(weight for _, weight in rows)
                    yield obj.matrix_world @ vertex.co, [(n, weight / total) for n, weight in rows]

    def clips(self):
        self.steps, out = {}, {}
        for name, clip in self.style["clips"]().items():
            if "speed" in clip:
                out[name] = self.gait(name, clip)
            else:
                out[name] = self.play(**clip)
        return out

    def gait(self, name, clip):
        """Corrida de andar.py, com as poses passando pelas mesmas molas."""
        self.catch = []
        base = {k: v if len(v) > 1 else v[0] for k, v in clip["base"].items()}
        self.base = base
        _, self.steps[name] = andar.biped(self, dict(clip, name=name, base=base))
        keys, self.catch = self.catch, None
        frames = len(keys) - 1
        rows = {k: [p[k] for p in keys] for k in keys[0]}
        for one, source in SPLIT.items():
            rows[one] = rows[source]
        for one, (freq, damp) in SPRING.items():
            if one not in ("hip", "hips"):
                rows[one] = spring(rows[one], freq * 2.2, damp, True)
        self.ride = 0.0
        return self.build(rows, frames, True, 0.0, None)

    def play(self, keys, frames, loop=False, air=False, tight=(), alive=1.0, layer=None):
        """`tight`: partes que chegam no quadro certo, sem mola. `layer(quadro, pose)`: por cima."""
        n = self.nature
        rows = {}
        for name in list(REST) + list(SPLIT):
            track = Track(keys, SPLIT.get(name, name), frames, loop)
            if name in FEET and not air:
                rows[name] = [track.step(f) for f in range(frames + 1)]
                continue
            lead = LEAD.get(name, 0.0) * n["late"]
            values = [track.at(f + lead) for f in range(frames + 1)]
            if name in SPRING:
                freq, damp = SPRING[name]
                freq *= n["spring"] * (2.6 if name in tight else 1.0)
                values = spring(values, freq, damp * n["damp"], loop)
            rows[name] = values
        self.ride = 1.0 if air else None
        return self.build(rows, frames, loop, alive * n["breath"], layer)

    def build(self, rows, frames, loop, breath, layer):
        self.trail, self.spots, self.aims = {}, {}, {}
        lap = round(frames / BREATH) or 1
        pace = lap / frames if loop else 1.0 / BREATH
        rock = max(lap // 2, 1) / frames if loop else 0.5 / BREATH
        for turn_ in range(2 if loop else 1):
            done = []
            for f in range(frames + 1):
                p = {name: row[f] for name, row in rows.items()}
                self.breathe_in(p, f * pace, breath)
                self.shift_weight(p, f * rock, breath * self.nature["sway"])
                if layer:
                    layer(f, p)
                done.append(self.set_pose(p))
        return done

    def breathe_in(self, p, t, much):
        """Peito, ombros, braços e cabeça, um depois do outro."""
        if much <= 0:
            return
        wave = lambda late: math.sin(math.tau * (t - late))  # noqa: E731
        add = lambda name, *by: p.update(  # noqa: E731
            {name: tuple(a + b * much for a, b in zip(p[name], by))})
        add("hip", 0, 0, -0.007 * wave(0.0))
        add("chest", 0.8 * wave(0.45), -2.4 * wave(0.0), 0.7 * wave(0.4))
        add("head", 1.2 * wave(0.6), 1.6 * wave(0.12), 1.0 * wave(0.5))
        for low, late in (("l", 0.08), ("r", 0.12)):
            add("sh_" + low, 2.6 * wave(late), 0)
            add("arm_" + low, 0.012 * wave(late + 0.05), 0.01 * wave(late + 0.2), 0.01 * wave(late))

    def shift_weight(self, p, t, much):
        """O quadril vai para cima de um pé e tomba; tronco e cabeça compensam, atrasados."""
        rock = lambda late: much * math.sin(math.tau * (t - late))  # noqa: E731
        d, f, c = p["hip"]
        p["hip"] = (d + 0.016 * rock(0.0), f + 0.006 * rock(0.3), c)
        for name, yaw, roll, late in (
            ("hips", 1.2, -1.8, 0.03), ("chest", -1.6, 2.2, 0.1), ("head", -1.8, 1.6, 0.2)):
            a, b, e = p[name]
            p[name] = (a + yaw * rock(late), b, e + roll * rock(late))

    def apply(self, p):
        """Chamado por andar.py: guarda a pose para passar pelas molas depois."""
        self.catch.append({
            **REST, **{k: v if isinstance(v, tuple) else (v,) for k, v in p.items() if k in REST}})
        for low in "lr":
            self.catch[-1]["knee_" + low] = p.get("knee", (0.1, 0))

    def set_pose(self, p):
        held = {side: min(max(p["plant_" + low][0], 0.0), 1.0) for side, low, _ in SIDES}
        held = {side: much for side, much in held.items() if much > 0.01}
        self.spots = {side: spot for side, spot in self.spots.items() if side in held}
        if not held:
            return self.solve(p, 0.0)
        # Quanto o corpo desce para a mão chegar ao chão.
        drop, trail = 0.0, self.trail
        full = {**p, **{"plant_" + side.lower(): (1.0,) for side in held}}
        for _ in range(5):
            self.trail = {side: [v.copy() for v in row] for side, row in trail.items()}
            self.solve(full, drop)
            gap = max(self.lowest(side) for side in held)
            if gap < 0.002:
                break
            drop = min(drop + gap, STOOP * self.leg)
        if gap > 0.01 and max(held.values()) > 0.98:
            print("  mão longe do chão: %.3f" % gap)
        self.trail = trail
        done = self.solve(p, drop * max(held.values()))
        for side, much in held.items():
            if much > 0.98:
                spot, age = self.spots.get(side, (self.aims[side], 0))
                spot = spot.lerp(self.aims[side], max(1.0 - age / SKID, 0.0))
                self.spots[side] = (spot, age + 1)
        return done

    def lowest(self, side):
        """Altura do ponto mais baixo da mão."""
        b, moves = self.body, {}
        for name in {name for _, rows in self.palms[side] for name, _ in rows}:
            moves[name] = b.at(name) @ b.rest[name].inverted()
        return min(sum((moves[n] @ point).z * weight for n, weight in rows)
                   for point, rows in self.palms[side])

    def solve(self, p, drop):
        b = self.body
        b.clear()
        b.shift("Hip", world(*p["hip"]) * self.leg - Vector((0, 0, drop)))
        b.spin("Hip", turn(*p["hips"]))
        for bone, part, share in (
            ("Waist", "spine_a", 0.34), ("Spine01", "spine_b", 0.33), ("Spine02", "spine_c", 0.33)):
            b.spin(bone, turn(*(x * share for x in p[part])))
        b.spin("Spine02", turn(*p["chest"]))
        b.spin("NeckTwist01", turn(*(x * 0.45 for x in p["neck"])))
        b.spin("Head", turn(*(x * 0.55 for x in p["head"])))
        feet = [self.sole(p, *side) for side in SIDES]
        self.settle(feet)
        for side, target, yaw, knee, tilt, flat in feet:
            b.reach(side + "_Thigh", side + "_Calf", side + "_Foot", target, knee)
            b.orient(side + "_Foot", yaw @ turn(0, tilt, 0))
            if flat > 0:
                # A ponta fica no chão quando o calcanhar sobe.
                b.spin(side + "_ToeBase", Quaternion(yaw @ Vector((1, 0, 0)),
                                                     math.radians(-tilt * 0.8 * flat)))
        face = turn(p["hips"][0] + p["spine_c"][0] + p["chest"][0], 0, 0)
        leaned = b.at("Spine02").to_quaternion() @ b.rest["Spine02"].to_quaternion().inverted()
        face = face.slerp(leaned, min(max(p["tie"][0], 0.0), 1.0))
        for side, low, sign in SIDES:
            self.set_arm(p, side, low, sign, face)
        lift(b, self.points, "Hip")
        if abs(p["whirl"][0]) > 0.01:
            b.spin("Hip", turn(p["whirl"][0], 0, 0))
        return snapshot(b)

    def sole(self, p, side, low, sign):
        """Onde o tornozelo vai, para onde o pé e o joelho apontam."""
        d, f, c = p["foot_" + low]
        tilt, yaw = p["toe_" + low][0], turn(p["turn_" + low][0], 0, 0)
        target = self.feet[side] + world(sign * d, f, c) * self.leg
        up = math.radians(max(tilt, 0))
        flat = 1.0 - min(max(c, 0) / 0.1, 1.0) if tilt > 0 else 0.0
        ride = SOFT(min(max((c - 0.05) / 0.25, 0.0), 1.0)) if self.ride is None else self.ride
        target.z += self.toes * math.sin(up) * (1.0 - ride)
        if ride > 0:
            hung = self.body.head(side + "_Thigh") + world(sign * (d + self.splay), f, c - 1) * self.leg
            target = target.lerp(hung, ride)
            flat *= 1.0 - ride
        target += yaw @ Vector((0, -self.toes * (1 - math.cos(up)) * flat, 0))
        out, down = p["knee_" + low]
        half = turn(p["turn_" + low][0] * 0.8, 0, 0)
        return side, target, yaw, half @ world(sign * out, 1, down), tilt, flat

    def settle(self, feet):
        """Perna que não alcança o chão: o quadril desce, em vez de o pé sair do lugar."""
        drop = 0.0
        for side, target, *_ in feet:
            if self.ride == 1.0 or target.z > self.feet[side].z + self.toes * 1.2:
                continue
            top = self.body.head(side + "_Thigh")
            flat = math.hypot(target.x - top.x, target.y - top.y)
            room = math.sqrt(max((self.leg * STRAIGHT) ** 2 - flat * flat, 0.0))
            drop = max(drop, top.z - target.z - room)
        if drop > 0:
            self.body.shift("Hip", Vector((0, 0, -drop)))

    def set_arm(self, p, side, low, sign, face):
        b = self.body
        d, f, c = p["arm_" + low]
        up, front = p["sh_" + low]
        # O ombro acompanha o braço: sobe quando ele passa da altura do peito e avança no alcance.
        up += (26 * max(c + 0.15, 0) - 5 * max(-c, 0)) * self.nature["shoulder"]
        front += 16 * f * self.nature["shoulder"]
        b.spin(side + "_Clavicle", turn(sign * front, 0, -sign * up))
        way = face @ world(sign * d, f, c)
        hand = b.head(side + "_Upperarm") + way * self.arm
        hand.z = max(hand.z, self.claw * 0.6)
        held = min(max(p["plant_" + low][0], 0.0), 1.0)
        self.aims[side] = hand.copy()
        if side in self.spots:
            hand.xy = hand.xy.lerp(self.spots[side][0].xy, held)
        elbow = face @ world(*(x * s for x, s in zip(p["pole_" + low], (sign, 1, 1))))
        b.reach(side + "_Upperarm", side + "_Forearm", side + "_Hand", hand, elbow)
        fore = (b.head(side + "_Hand") - b.head(side + "_Forearm")).normalized()
        grip, point, thumb = (min(max(x, 0.0), 1.0) for x in p["grip_" + low])
        palm = face @ world(*(x * s for x, s in zip(p["palm_" + low], (sign, 1, 1))))
        palm = palm - fore * palm.dot(fore)
        palm = palm.normalized() if palm.length > 0.05 else fore.orthogonal().normalized()
        fingers = self.drag(side, fore, 0.95 * (1.0 - 0.7 * grip))
        bend = math.radians(p["bend_" + low][0])
        fingers = (fingers * math.cos(bend) + palm * math.sin(bend)).normalized()
        if held > 0.01:
            down = Vector((0, 0, -1))
            if grip > 0.5:
                rest = down
            else:
                rest, palm = Vector((fore.x, fore.y, 0)).normalized(), palm.lerp(down, held).normalized()
            fingers = fingers.lerp(rest, held).normalized()
        self.close(side, sign, fingers, palm, grip, point, thumb)
        for _ in range(3 if held > 0.01 else 0):
            hand.z -= self.lowest(side) * held
            b.reach(side + "_Upperarm", side + "_Forearm", side + "_Hand", hand, elbow)
            b.hand(side, fingers, palm, 0.0)

    def drag(self, side, fore, loose):
        """A mão solta fica para trás do antebraço e chega depois dele."""
        if side not in self.trail:
            self.trail[side] = [fore.copy(), Vector()]
        place, speed = self.trail[side]
        rate = math.tau * 6.5 * self.nature["spring"]
        for _ in range(STEPS):
            speed += (rate * rate * (fore - place) - 0.9 * rate * speed) / andar.FPS / STEPS
            place += speed / andar.FPS / STEPS
        gap = place - fore
        if gap.length > 0.7:
            gap = gap * (0.7 / gap.length)
        return (fore + gap * loose).normalized()

    def close(self, side, sign, fingers, palm, grip, point, thumb):
        """Mão: do mindinho ao indicador, cada dedo fecha um pouco menos."""
        b = self.body
        b.hand(side, fingers, palm, 0.0)
        axis = fingers.cross((palm - fingers * palm.dot(fingers)).normalized())
        for finger, more, fan in zip(FINGERS, (0.82, 0.95, 1.05, 1.15), (-7, -2, 3, 8)):
            shut = grip * (more if grip < 0.9 else 1.0)
            if finger == "Index":
                shut *= 1.0 - point
            open_ = Quaternion(palm, math.radians(-sign * fan * max(0.6 - grip, 0) * 1.6))
            b.spin(f"{side}_{finger}1", open_)
            for joint, amount in ((1, 70), (2, 80), (3, 40)):
                b.spin(f"{side}_{finger}{joint}", Quaternion(axis, math.radians(amount * shut)))
        for joint, tip, way in ((1, 2, (0.9, 0.45)), (2, 3, (0.55, 0.85))):
            bone, tip = f"{side}_Thumb{joint}", f"{side}_Thumb{tip}"
            now = b.head(tip) - b.head(bone)
            goal = fingers * way[0] + palm * way[1]
            goal = goal.lerp(axis * sign * 1.0, thumb)
            b.spin(bone, Quaternion().slerp(now.rotation_difference(goal), max(grip, thumb)))
