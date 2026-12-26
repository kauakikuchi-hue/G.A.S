"""Animações do agente feitas para o corpo chibi e para os tempos do jogo (60 quadros/s).

Direções do personagem: d = direita, f = frente, c = cima, em unidades do modelo.
Ângulos em graus: giro + vira à esquerda, inclina + vai para a frente, tomba + vai à direita.
"""

import math

import bpy
from mathutils import Matrix, Quaternion, Vector

# Velocidade do agente (data/agent_cube_stats.tres) e escala do modelo na cena.
MOVE_SPEED = 6.2
MODEL_SCALE = 1.4
FPS = 60

KNEE_PAD = 0.045  # do osso do joelho até a frente da joelheira

FINGERS = ("Index", "Mid", "Ring", "Pinky")


def world(d, f, c):
    return Vector((-d, -f, c))


def turn(giro=0.0, inclina=0.0, tomba=0.0):
    return (
        Quaternion((0, 0, 1), math.radians(giro))
        @ Quaternion((1, 0, 0), math.radians(inclina))
        @ Quaternion((0, -1, 0), math.radians(tomba))
    )


def mix(a, b, t):
    if isinstance(a, (tuple, list)):
        return tuple(mix(x, y, t) for x, y in zip(a, b))
    return a + (b - a) * t


EASE = {
    "linear": lambda t: t,
    "sai": lambda t: 1 - (1 - t) ** 3,
    "entra": lambda t: t**2,
    "suave": lambda t: t * t * (3 - 2 * t),
}


class Body:
    """Esqueleto calculado aqui mesmo, sem depender da cena: rápido e exato."""

    def __init__(self, rig):
        self.rest, self.parent, self.link = {}, {}, {}
        for bone in rig.data.bones:
            self.rest[bone.name] = rig.matrix_world @ bone.matrix_local
            self.parent[bone.name] = bone.parent.name if bone.parent else None
        for name, up in self.parent.items():
            self.link[name] = self.rest[up].inverted() @ self.rest[name] if up else self.rest[name]
        self.clear()

    def clear(self):
        self.basis = {name: Matrix() for name in self.rest}
        self.cache = {}

    def base(self, name):
        up = self.parent[name]
        return self.at(up) @ self.link[name] if up else self.link[name]

    def at(self, name):
        if name not in self.cache:
            self.cache[name] = self.base(name) @ self.basis[name]
        return self.cache[name]

    def head(self, name):
        return self.at(name).translation.copy()

    def put(self, name, matrix):
        self.basis[name] = self.base(name).inverted() @ matrix
        self.cache = {}

    def spin(self, name, rotation):
        pose = self.at(name)
        place = Matrix.Translation(pose.translation)
        self.put(name, place @ rotation.to_matrix().to_4x4() @ place.inverted() @ pose)

    def shift(self, name, offset):
        self.put(name, Matrix.Translation(offset) @ self.at(name))

    def orient(self, name, rotation):
        """Giro absoluto: a pose de descanso do osso, virada por `rotation`."""
        spun = rotation.to_matrix().to_4x4() @ self.rest[name].to_quaternion().to_matrix().to_4x4()
        self.put(name, Matrix.Translation(self.head(name)) @ spun)

    def aim(self, name, tip, target):
        start = self.head(name)
        self.spin(name, (self.head(tip) - start).rotation_difference(target - start))

    def reach(self, upper, lower, end, target, pole):
        """Dois ossos até o alvo, com o joelho ou cotovelo virado para `pole`. Devolve o erro."""
        root = self.head(upper)
        a = (self.head(lower) - root).length
        b = (self.head(end) - self.head(lower)).length
        way = target - root
        size = min(max(way.length, abs(a - b) + 1e-4), (a + b) * 0.999)
        way.normalize()
        side = pole - way * pole.dot(way)
        side.normalize()
        along = (a * a - b * b + size * size) / (2 * size)
        joint = root + way * along + side * math.sqrt(max(a * a - along * along, 0))
        self.aim(upper, lower, joint)
        self.aim(lower, end, root + way * size)
        return (self.head(end) - target).length

    def hand(self, side, fingers, palm, grip):
        """`fingers`: para onde a mão aponta. `palm`: para onde a palma olha. `grip`: 0 a 1."""
        name = side + "_Hand"
        out = Vector((-1 if side == "R" else 1, 0, 0))
        down = Vector((0, 0, -1))
        fingers = fingers.normalized()
        palm = (palm - fingers * palm.dot(fingers)).normalized()
        rest = Matrix((out, down, out.cross(down))).transposed()
        goal = Matrix((fingers, palm, fingers.cross(palm))).transposed()
        self.orient(name, (goal @ rest.transposed()).to_quaternion())
        axis = fingers.cross(palm)
        for finger in FINGERS:
            for joint, amount in ((1, 70), (2, 80), (3, 40)):
                self.spin(f"{side}_{finger}{joint}", Quaternion(axis, math.radians(amount * grip)))
        # O polegar fecha por cima dos dedos; sem isto o soco vira um "joinha".
        for joint, tip, way in ((1, 2, (0.9, 0.45)), (2, 3, (0.55, 0.85))):
            bone, tip = f"{side}_Thumb{joint}", f"{side}_Thumb{tip}"
            now = self.head(tip) - self.head(bone)
            closed = now.rotation_difference(fingers * way[0] + palm * way[1])
            self.spin(bone, Quaternion().slerp(closed, grip))


STANCE = {
    "quadril": (0.0, 0.0, -0.030),
    "bacia": (0, 0, 0),
    "tronco": (0, 6, 0),
    "cabeca": (0, 0, 0),
    # posição, dedos, palma, fecho da mão
    "mao_d": ((0.17, 0.13, 0.37), (-0.25, 1, 0.05), (-1, -0.2, 0), 0.9),
    "mao_e": ((-0.16, 0.13, 0.40), (0.35, 1, 0.3), (1, -0.3, 0), 0.9),
    "pe_d": (0.085, -0.055, 0.0, -18),
    "pe_e": (-0.080, 0.050, 0.0, 8),
    # para onde cada cotovelo aponta (o lado de fora é sempre positivo)
    "cotovelo_d": (0.75, -0.35, -0.8),
    "cotovelo_e": (0.75, -0.35, -0.8),
    "mundo": 0.0,
}


def pose(**changes):
    return {**STANCE, **changes}


def apply(body, p):
    """Monta o corpo a partir dos números da pose. Devolve o maior erro de alcance dos pés."""
    body.clear()
    body.shift("Hip", world(*p["quadril"]))
    body.spin("Hip", turn(*p["bacia"]))
    third = turn(*(x / 3 for x in p["tronco"]))
    for name in ("Waist", "Spine01", "Spine02"):
        body.spin(name, third)
    chest = body.at("Spine02") @ body.rest["Spine02"].inverted()
    spin = chest.to_quaternion()
    for side, key, sign in (("R", "mao_d", 1), ("L", "mao_e", -1)):
        place, fingers, palm, grip = p[key]
        keep = p["mundo"]
        bend = p["cotovelo" + key[-2:]]
        target = (chest @ world(*place)).lerp(world(*place), keep)
        fingers = (spin @ world(*fingers)).lerp(world(*fingers), keep)
        palm = (spin @ world(*palm)).lerp(world(*palm), keep)
        # A clavícula acompanha a mão um pouco, para o ombro não parecer preso.
        shoulder = body.head(side + "_Clavicle")
        arm = body.head(side + "_Upperarm") - shoulder
        swing = arm.rotation_difference(target - shoulder)
        body.spin(side + "_Clavicle", Quaternion().slerp(swing, 0.18))
        body.reach(
            side + "_Upperarm",
            side + "_Forearm",
            side + "_Hand",
            target,
            spin @ world(bend[0] * sign, bend[1], bend[2]),
        )
        body.hand(side, fingers, palm, grip)
    look = turn(*p["cabeca"])
    neck = body.at("Spine02").to_quaternion() @ body.rest["Spine02"].to_quaternion().inverted()
    body.orient("NeckTwist01", neck.slerp(look, 0.5))
    body.orient("Head", look)
    worst = 0.0
    for side, key in (("R", "pe_d"), ("L", "pe_e")):
        d, f, lift, yaw = p[key][:4]
        tilt = p[key][4] if len(p[key]) > 4 else 0.0
        ankle = world(d, f, body.rest[side + "_Foot"].translation.z + lift)
        front = (turn(giro=yaw * 0.6 + p["bacia"][0] * 0.4) @ world(0, 1, 0.15)).normalized()
        worst = max(
            worst, body.reach(side + "_Thigh", side + "_Calf", side + "_Foot", ankle, front)
        )
        body.orient(side + "_Foot", turn(giro=yaw, inclina=tilt))
        if tilt > 0:
            # Calcanhar no ar: os dedos do pé continuam apoiados.
            flat = min(tilt, 45.0) / tilt
            body.orient(side + "_ToeBase", turn(giro=yaw, inclina=tilt * (1 - flat)))
    return worst


def frames(body, keys):
    """keys: [(quadro, pose, curva até ele)]. Devolve uma pose de ossos por quadro."""
    result = []
    for frame in range(keys[-1][0] + 1):
        after = next(i for i, k in enumerate(keys) if k[0] >= frame)
        if keys[after][0] == frame:
            current = keys[after][1]
        else:
            a, b = keys[after - 1], keys[after]
            t = EASE[b[2]]((frame - a[0]) / (b[0] - a[0]))
            current = {k: mix(a[1][k], b[1][k], t) for k in STANCE}
        worst = apply(body, current)
        if worst > 0.012:
            print(f"  aviso: quadro {frame}, perna não alcança por {worst:.3f}")
        result.append(snapshot(body))
    return result


def snapshot(body):
    return {n: [m.to_translation(), m.to_quaternion()] for n, m in body.basis.items()}


# --- Tiro -------------------------------------------------------------------------------------
# A arma aponta para a frente no espaço do mundo; só o tronco e os braços entram no jogo, e as
# pernas ficam com a corrida ou com o parado.
AIM = pose(
    quadril=(0, 0.0, -0.028),
    bacia=(0, 0, 0),
    tronco=(-6, 7, 0),
    cabeca=(0, 2, 0),
    mao_d=((0.030, 0.222, 0.487), (-0.02, 1, 0), (-1, 0, 0.0), 0.95),
    mao_e=((-0.052, 0.200, 0.468), (0.45, 1, 0.12), (1, -0.45, 0.2), 0.8),
    mundo=1.0,
)
AIM_BREATH = {**AIM, "tronco": (-6, 8.2, 0), "cabeca": (0, 3, 0)}
KICK = {
    **AIM,
    "tronco": (-9, -3, 0),
    "cabeca": (0, -4, 0),
    "mao_d": ((0.035, 0.165, 0.535), (-0.02, 1, 0.42), (-1, 0, 0.0), 0.95),
    "mao_e": ((-0.050, 0.150, 0.508), (0.45, 1, 0.45), (1, -0.45, 0.2), 0.8),
}


def aim(body):
    return frames(body, [(0, AIM, ""), (45, AIM_BREATH, "suave"), (90, AIM, "suave")])


def shoot(body):
    """Só o coice, a partir do disparo: 15 quadros (recuperação de data/attack_pistol.tres)."""
    return frames(
        body,
        [(0, AIM, ""), (2, KICK, "sai"), (10, AIM_BREATH, "suave"), (15, AIM, "suave")],
    )


# --- Golpes -----------------------------------------------------------------------------------
def attack_light_1(body):
    """4 + 3 + 12: coronhada da direita para a esquerda."""
    wind = pose(
        quadril=(0.012, -0.015, -0.040),
        bacia=(-16, 0, 0),
        tronco=(-34, 2, 5),
        cabeca=(-6, 2, 0),
        mao_d=((0.255, 0.030, 0.500), (0.55, 0.8, 0.2), (-0.8, 0.55, 0), 1.0),
        mao_e=((-0.130, 0.160, 0.440), (0.4, 1, 0.3), (1, -0.3, 0), 1.0),
        pe_e=(-0.080, 0.060, 0.0, 8),
    )
    hit = pose(
        quadril=(-0.005, 0.040, -0.052),
        bacia=(10, 4, 0),
        tronco=(20, 12, -4),
        cabeca=(4, 6, 0),
        mao_d=((0.110, 0.245, 0.480), (-0.5, 1, 0), (-1, -0.5, 0), 1.0),
        mao_e=((-0.190, 0.060, 0.400), (0.2, 1, 0.2), (1, -0.2, 0), 1.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.012, -22, 14),
    )
    follow = pose(
        quadril=(-0.015, 0.045, -0.055),
        bacia=(16, 4, 0),
        tronco=(42, 13, -6),
        cabeca=(8, 6, 0),
        mao_d=((-0.030, 0.225, 0.450), (-1, 0.55, -0.1), (-0.5, -1, 0), 1.0),
        mao_e=((-0.215, 0.000, 0.390), (0, 1, 0.1), (1, 0, 0), 1.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.016, -24, 18),
    )
    settle = {**follow, "tronco": (38, 11, -5), "mao_d": mix(follow["mao_d"], hit["mao_d"], 0.15)}
    return frames(
        body,
        [(0, pose(tronco=(-14, 4, 2)), ""), (3, wind, "sai"), (5, hit, "entra")]
        + [(7, follow, "sai"), (10, settle, "suave"), (18, pose(), "suave")],
    )


def attack_light_2(body):
    """3 + 3 + 12: gancho de esquerda, no sentido contrário ao primeiro."""
    guard = ((0.120, 0.130, 0.440), (-0.35, 1, 0.3), (-1, -0.3, 0), 1.0)
    wind = pose(
        quadril=(-0.015, 0.010, -0.045),
        bacia=(16, 2, 0),
        tronco=(36, 6, -6),
        cabeca=(6, 4, 0),
        mao_d=guard,
        mao_e=((-0.255, 0.040, 0.470), (-0.45, 0.9, 0.1), (0.9, 0.45, 0), 1.0),
        pe_e=(-0.080, 0.075, 0.0, 8),
    )
    hit = pose(
        quadril=(0.005, 0.045, -0.052),
        bacia=(-10, 4, 0),
        tronco=(-18, 12, 4),
        cabeca=(-4, 6, 0),
        mao_d=((0.190, 0.040, 0.400), (-0.2, 1, 0.2), (-1, -0.2, 0), 1.0),
        mao_e=((-0.105, 0.250, 0.500), (0.6, 1, 0.1), (1, -0.6, 0), 1.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.012, -22, 14),
    )
    follow = pose(
        quadril=(0.015, 0.045, -0.050),
        bacia=(-16, 4, 0),
        tronco=(-42, 11, 7),
        cabeca=(-8, 5, 0),
        mao_d=((0.215, -0.010, 0.390), (0, 1, 0.1), (-1, 0, 0), 1.0),
        mao_e=((0.030, 0.225, 0.520), (1, 0.55, 0.2), (0.5, -1, 0), 1.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.010, -20, 12),
    )
    settle = {**follow, "tronco": (-37, 10, 6), "mao_e": mix(follow["mao_e"], hit["mao_e"], 0.15)}
    return frames(
        body,
        [(0, pose(tronco=(18, 6, -3), mao_d=guard), ""), (2, wind, "sai"), (4, hit, "entra")]
        + [(6, follow, "sai"), (9, settle, "suave"), (17, pose(), "suave")],
    )


def attack_heavy(body):
    """8 + 4 + 20: pancada de cima para baixo, com o corpo todo."""
    wind = pose(
        quadril=(0.010, -0.045, -0.020),
        bacia=(-18, -4, 0),
        tronco=(-30, -16, 6),
        cabeca=(-4, -8, 0),
        mao_d=((0.265, 0.010, 0.730), (0.1, 0.2, 1), (-0.6, 1, 0), 1.0),
        mao_e=((-0.150, 0.215, 0.520), (0.2, 1, 0.4), (1, -0.2, 0), 0.6),
        pe_e=(-0.080, 0.085, 0.045, 6, -14),
        pe_d=(0.085, -0.070, 0.0, -24),
    )
    hit = pose(
        quadril=(0.0, 0.075, -0.085),
        bacia=(10, 10, 0),
        tronco=(16, 30, -4),
        cabeca=(3, 16, 0),
        mao_d=((0.080, 0.290, 0.560), (-0.25, 1, 0.25), (-1, -0.25, 0), 1.0),
        mao_e=((-0.215, -0.030, 0.420), (0, 0.6, -0.6), (1, 0, 0), 1.0),
        pe_e=(-0.085, 0.165, 0.0, 6),
        pe_d=(0.085, -0.060, 0.040, -26, 34),
    )
    follow = pose(
        quadril=(-0.005, 0.085, -0.100),
        bacia=(14, 13, 0),
        tronco=(26, 40, -5),
        cabeca=(5, 20, 0),
        mao_d=((0.045, 0.290, 0.500), (-0.35, 1, 0.15), (-1, -0.35, 0), 1.0),
        mao_e=((-0.225, -0.090, 0.450), (-0.1, 0.4, -0.8), (1, 0, 0), 1.0),
        pe_e=(-0.085, 0.165, 0.0, 6),
        pe_d=(0.085, -0.060, 0.046, -26, 38),
    )
    settle = {**follow, "quadril": (-0.005, 0.078, -0.088), "tronco": (22, 34, -4)}
    return frames(
        body,
        [(0, pose(tronco=(-8, 0, 2)), ""), (6, wind, "sai"), (7, wind, "linear")]
        + [(9, hit, "entra"), (11, follow, "sai"), (17, settle, "suave"), (31, pose(), "suave")],
    )


def finish_1(body):
    """42 quadros, impacto no 26: a bota prende o corpo caído e a coronha desce com as duas mãos."""
    lift = pose(
        quadril=(0.012, -0.020, -0.020),
        tronco=(-6, -8, 3),
        cabeca=(0, 16, 0),
        mao_d=((0.160, 0.150, 0.560), (-0.2, 1, 0.5), (-1, -0.2, 0), 1.0),
        mao_e=((-0.120, 0.190, 0.560), (0.3, 1, 0.5), (1, -0.3, 0), 1.0),
        pe_e=(-0.060, 0.150, 0.140, 4, -12),
    )
    pin = pose(
        quadril=(0.0, 0.030, -0.045),
        tronco=(0, 14, 0),
        cabeca=(0, 24, 0),
        mao_d=((0.110, 0.170, 0.600), (-0.2, 1, 0.6), (-1, -0.2, 0), 1.0),
        mao_e=((-0.080, 0.190, 0.600), (0.3, 1, 0.6), (1, -0.3, 0), 1.0),
        pe_e=(-0.060, 0.185, 0.085, 4),
    )
    wind = {
        **pin,
        "quadril": (0.0, -0.010, -0.010),
        "tronco": (-4, -22, 0),
        "cabeca": (0, 14, 0),
        "mao_d": ((0.070, 0.070, 0.830), (-0.1, -0.2, 1), (-0.8, 0.6, 0), 1.0),
        "mao_e": ((-0.040, 0.075, 0.800), (0.1, -0.2, 1), (0.8, 0.6, 0), 1.0),
        "pe_d": (0.085, -0.060, 0.030, -20, 26),
    }
    hit = {
        **pin,
        "quadril": (0.0, 0.055, -0.115),
        "bacia": (0, 14, 0),
        "tronco": (2, 46, 0),
        "cabeca": (0, 40, 0),
        "mao_d": ((0.045, 0.300, 0.380), (-0.1, 1, -0.5), (-1, 0, -0.2), 1.0),
        "mao_e": ((-0.035, 0.300, 0.410), (0.2, 1, -0.5), (1, 0, -0.2), 1.0),
        "pe_d": (0.085, -0.060, 0.046, -22, 36),
    }
    sink = {**hit, "quadril": (0.0, 0.062, -0.128), "tronco": (4, 52, 0)}
    return frames(
        body,
        [(0, pose(), ""), (6, lift, "suave"), (10, pin, "entra"), (19, wind, "sai")]
        + [(22, wind, "linear"), (26, hit, "entra"), (30, sink, "sai")]
        + [(34, pin, "suave"), (42, pose(), "suave")],
    )


def hurt(body):
    """Tranco curto: o tronco vai para trás, a cabeça chega depois."""
    jolt = pose(
        quadril=(0, -0.045, -0.040),
        bacia=(-6, -6, 0),
        tronco=(-10, -20, 4),
        cabeca=(-4, 6, 0),
        mao_d=((0.235, 0.170, 0.470), (0.3, 1, 0.5), (-1, 0.3, 0), 0.7),
        mao_e=((-0.275, 0.130, 0.430), (-0.5, 1, 0.3), (1, 0.5, 0), 0.4),
        pe_d=(0.085, -0.080, 0.0, -18),
    )
    late = {**jolt, "tronco": (-8, -14, 3), "cabeca": (-8, -20, 5)}
    back = pose(quadril=(0, -0.02, -0.050), tronco=(2, 13, 0), cabeca=(2, 9, 0))
    return frames(
        body,
        [(0, pose(), ""), (2, jolt, "sai"), (5, late, "sai"), (10, back, "suave")]
        + [(16, pose(), "suave")],
    )


def reload(body):
    """Pente novo da bolsa e ferrolho: 72 quadros (data/weapon_pistol.tres). O jogo estica."""
    up = ((0.075, 0.190, 0.470), (-0.35, 1, 0.45), (-1, -0.35, 0.0), 0.95)
    gun = pose(tronco=(-4, 8, 0), cabeca=(3, 12, 0), mao_d=up)
    pouch = {**gun, "mao_e": ((-0.150, 0.125, 0.325), (0.1, 0.6, -1), (1, 0.1, 0), 0.5)}
    grab = {**gun, "mao_e": ((-0.150, 0.130, 0.345), (0.1, 0.7, -0.8), (1, 0.1, 0), 0.95)}
    under = {**gun, "mao_e": ((-0.030, 0.190, 0.385), (0.35, 1, 0.5), (0.8, -0.3, 0.6), 0.85)}
    push = {
        **under,
        "mao_e": ((-0.022, 0.198, 0.428), (0.35, 1, 0.5), (0.8, -0.3, 0.6), 0.75),
        "mao_d": ((0.075, 0.190, 0.482), (-0.35, 1, 0.45), (-1, -0.35, 0.0), 0.95),
    }
    slide = {**gun, "mao_e": ((-0.030, 0.215, 0.520), (0.9, 0.8, 0.1), (0.2, -0.4, -1), 0.7)}
    rack = {
        **slide,
        "mao_e": ((-0.045, 0.165, 0.515), (0.9, 0.8, 0.1), (0.2, -0.4, -1), 0.8),
        "mao_d": ((0.080, 0.205, 0.472), (-0.35, 1, 0.35), (-1, -0.35, 0.0), 0.95),
    }
    return frames(
        body,
        [(0, gun, ""), (16, pouch, "suave"), (22, grab, "suave"), (38, under, "suave")]
        + [(42, push, "entra"), (47, push, "linear"), (56, slide, "suave"), (60, rack, "sai")]
        + [(64, rack, "linear"), (72, gun, "suave")],
    )


def dodge(body):
    """Arranco baixo e esticado, 13 quadros (data/dodge.tres). Mãos no mundo, longe das pernas."""
    crouch = pose(
        quadril=(0, 0.0, -0.085),
        bacia=(0, 10, 0),
        tronco=(0, 20, 0),
        cabeca=(0, 10, 0),
        mao_d=((0.215, 0.120, 0.300), (0, 1, -0.2), (-1, 0, 0), 0.95),
        mao_e=((-0.195, 0.170, 0.330), (0.3, 1, 0.2), (1, -0.3, 0), 0.9),
        cotovelo_d=(0.8, -0.8, -0.1),
        cotovelo_e=(0.9, -0.5, -0.2),
        pe_d=(0.085, -0.110, 0.030, -10, 40),
        pe_e=(-0.080, 0.080, 0.0, 6),
        mundo=1.0,
    )
    leap = pose(
        quadril=(0, 0.060, -0.045),
        bacia=(-8, 24, 0),
        tronco=(-10, 26, 0),
        cabeca=(0, 8, 0),
        mao_d=((0.255, -0.010, 0.330), (0.2, 0.3, -1), (-1, 0, 0), 0.95),
        mao_e=((-0.150, 0.330, 0.330), (0.3, 1, 0.2), (1, -0.3, 0), 0.9),
        cotovelo_d=(0.8, -0.6, 0.5),
        cotovelo_e=(1.0, -0.2, -0.1),
        pe_d=(0.080, -0.175, 0.110, -6, 75),
        pe_e=(-0.080, 0.170, 0.060, 4, -8),
        mundo=1.0,
    )
    return frames(
        body,
        [(0, crouch, ""), (3, leap, "sai"), (8, leap, "linear"), (13, crouch, "suave")],
    )


def idle(body):
    """Pronto, arma baixa à frente e longe das bolsas; respira e olha para os lados."""
    out = {**STANCE, "quadril": (0, 0, -0.034), "tronco": (0, 7.5, 0), "cabeca": (0, 1, 0)}
    left = {**out, "cabeca": (14, 0, 0), "tronco": (4, 7.5, 0)}
    right = {**out, "cabeca": (-12, 0, 0), "tronco": (-3, 7.5, 0)}
    return frames(
        body,
        [(0, STANCE, ""), (45, out, "suave"), (90, STANCE, "suave"), (120, left, "suave")]
        + [(165, left, "linear"), (205, right, "suave"), (250, right, "linear")]
        + [(285, STANCE, "suave"), (330, out, "suave"), (375, STANCE, "suave")],
    )


def downed(body):
    """Ferido, um joelho no chão e a mão no outro joelho, respirando pesado até o socorro chegar."""
    thigh = (body.rest["R_Calf"].translation - body.rest["R_Thigh"].translation).length
    drop = body.rest["R_Thigh"].translation.z - thigh - KNEE_PAD
    low = pose(
        quadril=(0.0, -0.030, -drop),
        bacia=(-4, 5, 0),
        tronco=(-4, 17, 3),
        cabeca=(-4, 15, 4),
        # No mundo, não no peito: a mão fica firme no joelho enquanto o tronco respira.
        mao_d=((0.205, 0.085, 0.215), (0.05, 0.75, -0.75), (-1, 0, 0), 0.95),
        mao_e=((-0.125, 0.125, 0.285), (0.25, 1, -0.55), (0.1, -0.5, -1), 0.45),
        cotovelo_d=(0.7, -0.9, -0.1),
        cotovelo_e=(1.0, -0.35, 0.05),
        pe_d=(0.095, -0.200, 0.088, -6, 78),
        pe_e=(-0.095, 0.110, 0.0, 10),
        mundo=1.0,
    )
    high = {**low, "tronco": (-3, 11, 2), "cabeca": (-3, 9, 2)}
    return frames(body, [(0, low, ""), (40, high, "suave"), (100, low, "suave")])


# --- Corrida ----------------------------------------------------------------------------------
RUN_FRAMES = 24
STANCE_FRAMES = 5
AIM_STANCE_FRAMES = 8
AIM_SPEED = 0.6  # move_multiplier de data/attack_pistol.tres
FOOT_STEP = MOVE_SPEED / MODEL_SCALE / FPS  # quanto o chão anda por quadro
CONTACT_FRONT = 0.195  # onde a ponta do pé pisa, à frente do quadril


def spline(points, t):
    """Curva suave que passa pelos pontos [(t, valores)]."""
    i = max(k for k, p in enumerate(points[:-1]) if p[0] <= t)
    i = min(i, len(points) - 2)

    def slope(k, axis):
        a, b = points[max(k - 1, 0)], points[min(k + 1, len(points) - 1)]
        return (b[1][axis] - a[1][axis]) / (b[0] - a[0])

    (t0, a), (t1, b) = points[i], points[i + 1]
    h, s = t1 - t0, (t - t0) / (t1 - t0)
    return tuple(
        (2 * s**3 - 3 * s**2 + 1) * a[k]
        + (s**3 - 2 * s**2 + s) * h * slope(i, k)
        + (-2 * s**3 + 3 * s**2) * b[k]
        + (s**3 - s**2) * h * slope(i + 1, k)
        for k in range(len(a))
    )


def run_foot(body, side, frame, speed=1.0, stance=STANCE_FRAMES):
    """(frente, altura, inclinação) do tornozelo. No apoio, a ponta anda junto com o chão."""
    gap = body.rest[side + "_Foot"].translation - body.rest[side + "_ToeBase"].translation
    back, high = gap.y, gap.z  # tornozelo atrás e acima da ponta do pé

    def planted(step):
        tilt = 58.0 * (step / stance) ** 1.6
        a = math.radians(tilt)
        toe = CONTACT_FRONT - FOOT_STEP * speed * step
        return (
            toe - back * math.cos(a) + high * math.sin(a),
            back * math.sin(a) + high * math.cos(a) - high,
            tilt,
        )

    if frame <= stance:
        return planted(frame)
    t = (frame - stance) / (RUN_FRAMES - stance)
    path = [
        (0.0, planted(stance)),
        (0.22, (-0.200, 0.135, 88.0)),
        (0.45, (-0.060, 0.135, 62.0)),
        (0.68, (0.110, 0.105, 12.0)),
        (0.86, (0.150, 0.050, -10.0)),
        (1.0, planted(0)),
    ]
    return spline(path, t)


def run_key(body, frame):
    """Pose da corrida num quadro do ciclo."""
    a = math.tau * (frame - STANCE_FRAMES / 2) / RUN_FRAMES
    swing = math.cos(a)  # 1 = meio do apoio da perna direita
    reach = math.cos(a + 0.65)  # 1 = perna direita na frente
    right = run_foot(body, "R", frame % RUN_FRAMES)
    left = run_foot(body, "L", (frame + RUN_FRAMES // 2) % RUN_FRAMES)
    go = (1 + reach) / 2
    arm_front, arm_back = (0.150, 0.170, 0.455), (0.215, -0.095, 0.385)
    aim_front, aim_back = (-0.35, 1, 0.65), (0.1, 0.9, -0.35)
    far, near = mix(arm_front, arm_back, go), mix(arm_back, arm_front, go)
    far_way, near_way = mix(aim_front, aim_back, go), mix(aim_back, aim_front, go)
    return pose(
        quadril=(0.010 * swing, 0.0, -0.034 - 0.020 * math.cos(2 * a)),
        bacia=(11 * reach, 8, -3 * swing),
        tronco=(-24 * reach, 13 + 2 * math.cos(2 * a), 4 * swing),
        cabeca=(-2 * reach, 5 + 2.5 * math.cos(2 * a - 0.9), 1.5 * swing),
        mao_d=(far, far_way, (-1, -0.2, 0), 0.95),
        mao_e=(
            (-near[0], near[1], near[2]),
            (-near_way[0], near_way[1], near_way[2]),
            (1, -0.2, 0),
            0.95,
        ),
        pe_d=(0.062, right[0], right[1], -4, right[2]),
        pe_e=(-0.062, left[0], left[1], 4, left[2]),
    )


def run(body):
    result, worst = [], 0.0
    for frame in range(RUN_FRAMES + 1):
        worst = max(worst, apply(body, run_key(body, frame)))
        result.append(snapshot(body))
    print(f"  corrida: maior erro de alcance do pé {worst:.4f}")
    return result


def run_aim(body):
    """Correr mirando: quadril quase parado, para a camada `shoot` por cima não balançar a arma."""
    result, worst = [], 0.0
    for frame in range(RUN_FRAMES + 1):
        a = math.tau * (frame - AIM_STANCE_FRAMES / 2) / RUN_FRAMES
        legs = (AIM_SPEED, AIM_STANCE_FRAMES)
        right = run_foot(body, "R", frame % RUN_FRAMES, *legs)
        left = run_foot(body, "L", (frame + RUN_FRAMES // 2) % RUN_FRAMES, *legs)
        p = {
            **AIM,
            "quadril": (0.008 * math.cos(a), 0.0, -0.040 - 0.009 * math.cos(2 * a)),
            "pe_d": (0.066, right[0], right[1], -4, right[2]),
            "pe_e": (-0.066, left[0], left[1], 4, left[2]),
        }
        worst = max(worst, apply(body, p))
        result.append(snapshot(body))
    print(f"  correr mirando: maior erro de alcance do pé {worst:.4f}")
    return result


def write(rig, name, poses):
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
            bone.keyframe_insert("location", frame=index)
            bone.keyframe_insert("rotation_quaternion", frame=index)
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for curve in bag.fcurves:
                    for key in curve.keyframe_points:
                        key.interpolation = "LINEAR"
    rig.animation_data.action = None
    print(f"ANIM {name}: {len(poses) - 1} quadros")


MADE = {
    "idle": idle,
    "run": run,
    "run_aim": run_aim,
    "aim": aim,
    "shoot": shoot,
    "attack_light_1": attack_light_1,
    "attack_light_2": attack_light_2,
    "attack_heavy": attack_heavy,
    "finish_1": finish_1,
    "hurt": hurt,
    "reload": reload,
    "dodge": dodge,
    "downed": downed,
}
