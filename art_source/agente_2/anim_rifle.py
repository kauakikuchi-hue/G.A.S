"""Animações do agente 2, com o rifle de precisão nas duas mãos (60 quadros/s).

Usa o esqueleto e as contas de art_source/agente_1/anim_chibi.py. Aqui a pose diz onde está o
rifle ("arma"), e as duas mãos saem dele, para nunca soltarem o cabo nem o guarda-mão.
"""

import math

import anim_chibi as chibi
from mathutils import Matrix, Vector

# Do osso da mão até o meio do punho da arma: ao longo dos dedos, para cima e para a palma.
GRIP_OFFSET = (0.065, 0.0096, 0.030)
FOREND_UP = 0.026  # altura do meio do guarda-mão, a partir do punho
HOLD = 0.150  # do punho até onde a mão esquerda segura

# arma: (pulso direito, para onde o cano aponta, tombo em graus, apoio, mão esquerda solta 0 a 1)
READY = ((0.135, 0.178, 0.405), (-0.62, 0.62, -0.42), 0.0, HOLD, 0.0)
FREE = ((-0.16, 0.13, 0.40), (0.35, 1, 0.3), (1, -0.3, 0), 0.9)

STANCE = {
    **chibi.STANCE,
    "tronco": (-14, 6, 0),
    "cabeca": (0, 0, 0),
    "cotovelo_d": (0.9, -0.6, -0.5),
    "cotovelo_e": (0.8, -0.2, -0.8),
    "mundo": 1.0,
    "arma": READY,
    "livre": FREE,
}
errors = {}


def pose(**changes):
    return {**STANCE, **changes}


def hands(p):
    """Posição e giro das duas mãos, em (direita, frente, cima), a partir do rifle."""
    wrist, way, roll, hold, loose = p["arma"]
    way = Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(way)
    a = math.radians(roll)
    side, up = side * math.cos(a) - up * math.sin(a), up * math.cos(a) + side * math.sin(a)
    out, high, inner = GRIP_OFFSET
    grip = Vector(wrist) + way * out + up * high - side * inner
    right = (tuple(wrist), tuple(way), tuple(-side), 0.95)
    # A esquerda apoia por baixo: palma para cima, dedos abraçando para a direita.
    palm = (up * 0.85 + side * 0.5).normalized()
    fingers = side * 0.62 + way * 0.70 - up * 0.2
    fingers = (fingers - palm * fingers.dot(palm)).normalized()
    left = grip + way * hold + up * FOREND_UP - palm * 0.036 - fingers * 0.060
    left = (tuple(left), tuple(fingers), tuple(palm), 0.55)
    return right, chibi.mix(left, p["livre"], loose)


def snap(body, p, name, frame):
    right, left = hands(p)
    full = {k: v for k, v in p.items() if k not in ("arma", "livre")}
    chibi.apply(body, {**full, "mao_d": right, "mao_e": left})
    for side, goal in (("R", right), ("L", left)):
        miss = (body.head(side + "_Hand") - chibi.world(*goal[0])).length
        if miss > errors.get((name, side), (0.006, 0))[0]:
            errors[(name, side)] = (miss, frame)
    return chibi.snapshot(body)


def frames(body, name, keys):
    result = []
    for frame in range(keys[-1][0] + 1):
        after = next(i for i, k in enumerate(keys) if k[0] >= frame)
        current = keys[after][1]
        if keys[after][0] != frame:
            a, b = keys[after - 1], keys[after]
            t = chibi.EASE[b[2]]((frame - a[0]) / (b[0] - a[0]))
            current = {k: chibi.mix(a[1][k], b[1][k], t) for k in STANCE}
        result.append(snap(body, current, name, frame))
    return result


# --- Tiro -------------------------------------------------------------------------------------
# Coronha no ombro direito, corpo de lado, luneta logo abaixo da máscara.
AIM = pose(
    quadril=(0, 0.0, -0.030),
    bacia=(0, 0, 0),
    tronco=(-34, 6, 0),
    cabeca=(-2, 5, 5),
    arma=((0.122, 0.125, 0.412), (-0.02, 1, 0), 0.0, HOLD, 0.0),
)
AIM_BREATH = {**AIM, "tronco": (-34, 7, 0), "cabeca": (-2, 5.8, 5)}
KICK = {
    **AIM,
    "tronco": (-42, -7, 0),
    "cabeca": (-4, -6, 3),
    "arma": ((0.130, 0.070, 0.422), (0.03, 1, 0.20), 0.0, HOLD, 0.0),
}
KICK_BACK = {**AIM, "tronco": (-37, 3, 0), "arma": ((0.125, 0.108, 0.416), (0, 1, 0.06), 0, HOLD, 0)}


def aim(body):
    return frames(body, "aim", [(0, AIM, ""), (45, AIM_BREATH, "suave"), (90, AIM, "suave")])


def shoot(body):
    """Coice pesado: 45 quadros, a recuperação de data/attack_sniper.tres."""
    keys = [(0, AIM, ""), (3, KICK, "sai"), (12, KICK_BACK, "suave"), (24, AIM_BREATH, "suave")]
    return frames(body, "shoot", keys + [(45, AIM, "suave")])


# --- Golpes: mesmos tempos do agente 1 --------------------------------------------------------
def attack_light_1(body):
    """4 + 3 + 12: varrida com o cano, da direita para a esquerda."""
    wind = pose(
        quadril=(0.012, -0.015, -0.040),
        bacia=(-14, 0, 0),
        tronco=(-46, 2, 4),
        cabeca=(-6, 2, 0),
        arma=((0.168, 0.122, 0.395), (0.30, 0.90, 0.22), 0.0, 0.12, 0.0),
        pe_e=(-0.080, 0.060, 0.0, 8),
    )
    hit = pose(
        quadril=(-0.005, 0.040, -0.052),
        bacia=(8, 4, 0),
        tronco=(-4, 12, -3),
        cabeca=(4, 6, 0),
        arma=((0.075, 0.235, 0.365), (-0.45, 0.90, -0.02), 0.0, 0.12, 0.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.012, -22, 14),
    )
    follow = pose(
        quadril=(-0.015, 0.045, -0.055),
        bacia=(14, 4, 0),
        tronco=(16, 13, -5),
        cabeca=(8, 6, 0),
        arma=((0.030, 0.245, 0.355), (-0.92, 0.42, -0.12), 0.0, 0.12, 0.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.016, -24, 18),
    )
    settle = {**follow, "tronco": (11, 11, -4)}
    return frames(
        body,
        "attack_light_1",
        [(0, pose(tronco=(-24, 4, 2)), ""), (3, wind, "sai"), (5, hit, "entra")]
        + [(7, follow, "sai"), (10, settle, "suave"), (18, pose(), "suave")],
    )


def attack_light_2(body):
    """3 + 3 + 12: coronhada, com o rifle deitado na frente do peito."""
    wind = pose(
        quadril=(0.010, -0.010, -0.045),
        bacia=(-10, 2, 0),
        tronco=(-30, 4, 3),
        cabeca=(-4, 3, 0),
        arma=((0.150, 0.165, 0.355), (-0.80, 0.58, 0.05), 0.0, 0.13, 0.0),
        pe_e=(-0.080, 0.075, 0.0, 8),
    )
    hit = pose(
        quadril=(-0.005, 0.048, -0.050),
        bacia=(12, 4, 0),
        tronco=(18, 10, -3),
        cabeca=(5, 5, 0),
        arma=((0.085, 0.270, 0.350), (-0.93, 0.30, 0.10), 0.0, 0.13, 0.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.014, -22, 16),
    )
    follow = pose(
        quadril=(-0.015, 0.050, -0.050),
        bacia=(18, 4, 0),
        tronco=(34, 11, -5),
        cabeca=(8, 5, 0),
        arma=((0.035, 0.280, 0.350), (-0.97, 0.16, 0.12), 0.0, 0.13, 0.0),
        pe_e=(-0.080, 0.110, 0.0, 8),
        pe_d=(0.085, -0.055, 0.016, -24, 18),
    )
    settle = {**follow, "tronco": (28, 10, -4)}
    return frames(
        body,
        "attack_light_2",
        [(0, pose(tronco=(-8, 6, -1)), ""), (2, wind, "sai"), (4, hit, "entra")]
        + [(6, follow, "sai"), (9, settle, "suave"), (17, pose(), "suave")],
    )


def attack_heavy(body):
    """8 + 4 + 20: o rifle sobe ao lado do capacete e desce como um machado."""
    guard = ((-0.150, 0.215, 0.520), (0.2, 1, 0.4), (1, -0.2, 0), 0.6)
    wind = pose(
        quadril=(0.010, -0.045, -0.020),
        bacia=(-18, -4, 0),
        tronco=(-34, -14, 6),
        cabeca=(-4, -8, 0),
        arma=((0.245, 0.040, 0.530), (0.20, 0.05, 0.98), 0.0, 0.12, 1.0),
        livre=guard,
        pe_e=(-0.080, 0.085, 0.045, 6, -14),
        pe_d=(0.085, -0.070, 0.0, -24),
    )
    hit = pose(
        quadril=(0.0, 0.075, -0.085),
        bacia=(10, 10, 0),
        tronco=(-10, 28, -3),
        cabeca=(3, 16, 0),
        arma=((0.095, 0.285, 0.315), (-0.12, 0.98, -0.10), 0.0, 0.09, 0.0),
        livre=guard,
        pe_e=(-0.085, 0.165, 0.0, 6),
        pe_d=(0.085, -0.060, 0.040, -26, 34),
    )
    follow = pose(
        quadril=(-0.005, 0.085, -0.100),
        bacia=(14, 13, 0),
        tronco=(-4, 36, -4),
        cabeca=(5, 20, 0),
        arma=((0.090, 0.285, 0.285), (-0.22, 0.92, -0.20), 0.0, 0.09, 0.0),
        livre=guard,
        pe_e=(-0.085, 0.165, 0.0, 6),
        pe_d=(0.085, -0.060, 0.046, -26, 38),
    )
    settle = {**follow, "quadril": (-0.005, 0.078, -0.088), "tronco": (-5, 34, -4)}
    return frames(
        body,
        "attack_heavy",
        [(0, pose(tronco=(-18, 0, 2)), ""), (5, wind, "sai")]
        + [(9, hit, "entra"), (12, follow, "sai"), (17, settle, "suave"), (31, pose(), "suave")],
    )


def finish_1(body):
    """42 quadros, impacto no 26: a bota prende o corpo caído e a coronha desce de ponta."""
    lift = pose(
        quadril=(0.012, -0.020, -0.020),
        tronco=(-12, -6, 3),
        cabeca=(0, 16, 0),
        arma=((0.130, 0.190, 0.480), (-0.30, 0.25, 0.90), 0.0, 0.12, 0.0),
        pe_e=(-0.060, 0.150, 0.140, 4, -12),
    )
    pin = pose(
        quadril=(0.0, 0.030, -0.045),
        tronco=(-6, 14, 0),
        cabeca=(0, 24, 0),
        arma=((0.080, 0.220, 0.500), (-0.12, 0.05, 1.0), 0.0, 0.12, 0.0),
        pe_e=(-0.060, 0.185, 0.085, 4),
    )
    wind = {
        **pin,
        "quadril": (0.0, -0.005, -0.010),
        "tronco": (-10, -16, 0),
        "cabeca": (0, 14, 0),
        "arma": ((0.080, 0.215, 0.520), (-0.10, -0.05, 1.0), 0.0, 0.05, 0.0),
        "pe_d": (0.085, -0.060, 0.030, -20, 26),
    }
    hit = {
        **pin,
        "quadril": (0.0, 0.055, -0.115),
        "bacia": (0, 14, 0),
        "tronco": (-4, 40, 0),
        "cabeca": (0, 40, 0),
        "arma": ((0.055, 0.290, 0.300), (-0.05, -0.20, 1.0), 0.0, 0.12, 0.0),
        "pe_d": (0.085, -0.060, 0.046, -22, 36),
    }
    sink = {
        **hit,
        "quadril": (0.0, 0.062, -0.128),
        "tronco": (-3, 45, 0),
        "arma": ((0.055, 0.295, 0.275), (-0.05, -0.22, 1.0), 0.0, 0.12, 0.0),
    }
    return frames(
        body,
        "finish_1",
        [(0, pose(), ""), (6, lift, "suave"), (10, pin, "entra"), (19, wind, "sai")]
        + [(22, wind, "linear"), (26, hit, "entra"), (30, sink, "sai")]
        + [(34, pin, "suave"), (42, pose(), "suave")],
    )


def hurt(body):
    jolt = pose(
        quadril=(0, -0.045, -0.040),
        bacia=(-6, -6, 0),
        tronco=(-22, -18, 4),
        cabeca=(-4, 6, 0),
        arma=((0.140, 0.125, 0.425), (-0.66, 0.68, -0.18), 0.0, HOLD, 0.0),
        pe_d=(0.085, -0.080, 0.0, -18),
    )
    late = {**jolt, "tronco": (-20, -13, 3), "cabeca": (-8, -20, 5)}
    back = pose(quadril=(0, -0.02, -0.050), tronco=(-12, 12, 0), cabeca=(2, 9, 0))
    return frames(
        body,
        "hurt",
        [(0, pose(), ""), (2, jolt, "sai"), (5, late, "sai"), (10, back, "suave")]
        + [(16, pose(), "suave")],
    )


def reload(body, tail=0):
    """A esquerda busca a munição na bolsa: 36 quadros por bala; `tail` acrescenta o ferrolho."""
    held = ((0.125, 0.150, 0.420), (-0.52, 0.80, 0.16), 14.0, HOLD, 0.0)
    free = (*held[:4], 1.0)
    base = pose(tronco=(-12, 9, 0), cabeca=(4, 13, 0), arma=held)
    pouch = {
        **base,
        "arma": free,
        "livre": ((-0.165, 0.120, 0.330), (0.1, 0.6, -1), (1, 0.1, 0), 0.85),
    }
    under = {
        **base,
        "arma": free,
        "livre": ((0.000, 0.215, 0.375), (0.6, 0.9, 0.35), (0.5, -0.2, 0.9), 0.8),
    }
    push = {**under, "livre": ((0.006, 0.222, 0.405), (0.6, 0.9, 0.35), (0.5, -0.2, 0.9), 0.7)}
    k = 2 if tail else 1
    keys = [(0, base, ""), (11 * k, pouch, "suave"), (14 * k, pouch, "linear")]
    keys += [(25 * k, under, "suave"), (28 * k, push, "entra"), (36 * k, base, "suave")]
    if tail:
        bolt = {**base, "arma": ((0.105, 0.125, 0.425), (-0.52, 0.80, 0.24), 6.0, HOLD, 0.0)}
        keys += [(88, bolt, "suave"), (93, base, "sai"), (72 + tail, base, "linear")]
    return frames(body, "reload", keys)


def dodge(body):
    crouch = pose(
        quadril=(0, 0.0, -0.085),
        bacia=(0, 10, 0),
        tronco=(-14, 18, 0),
        cabeca=(0, 10, 0),
        arma=((0.150, 0.215, 0.285), (-0.80, 0.58, 0.05), 0.0, 0.13, 0.0),
        pe_d=(0.085, -0.110, 0.030, -10, 40),
        pe_e=(-0.080, 0.080, 0.0, 6),
    )
    leap = pose(
        quadril=(0, 0.060, -0.045),
        bacia=(-8, 24, 0),
        tronco=(-18, 24, 0),
        cabeca=(0, 8, 0),
        arma=((0.150, 0.285, 0.300), (-0.84, 0.50, 0.10), 0.0, 0.13, 0.0),
        pe_d=(0.080, -0.175, 0.110, -6, 75),
        pe_e=(-0.080, 0.170, 0.060, 4, -8),
    )
    keys = [(0, crouch, ""), (3, leap, "sai"), (8, leap, "linear"), (13, crouch, "suave")]
    return frames(body, "dodge", keys)


def idle(body):
    out = pose(quadril=(0, 0, -0.034), tronco=(-14, 7.5, 0), cabeca=(0, 1, 0))
    left = {**out, "cabeca": (14, 0, 0), "tronco": (-11, 7.5, 0)}
    right = {**out, "cabeca": (-12, 0, 0), "tronco": (-17, 7.5, 0)}
    return frames(
        body,
        "idle",
        [(0, STANCE, ""), (45, out, "suave"), (90, STANCE, "suave"), (120, left, "suave")]
        + [(165, left, "linear"), (205, right, "suave"), (250, right, "linear")]
        + [(285, STANCE, "suave"), (330, out, "suave"), (375, STANCE, "suave")],
    )


def downed(body):
    """Um joelho no chão, apoiado no rifle em pé, com a mão esquerda no outro joelho."""
    thigh = (body.rest["R_Calf"].translation - body.rest["R_Thigh"].translation).length
    drop = body.rest["R_Thigh"].translation.z - thigh - chibi.KNEE_PAD
    low = pose(
        quadril=(0.0, -0.030, -drop),
        bacia=(-4, 5, 0),
        tronco=(12, 30, 20),
        cabeca=(-10, 4, -6),
        arma=((0.222, 0.125, 0.114), (0.27, 0.14, 0.95), 0.0, HOLD, 1.0),
        livre=((-0.125, 0.125, 0.285), (0.25, 1, -0.55), (0.1, -0.5, -1), 0.45),
        cotovelo_d=(0.8, -0.8, 0.0),
        cotovelo_e=(1.0, -0.35, 0.05),
        pe_d=(0.095, -0.200, 0.088, -6, 78),
        pe_e=(-0.095, 0.110, 0.0, 10),
    )
    high = {**low, "tronco": (12, 27, 19), "cabeca": (-9, 1, -6)}
    return frames(body, "downed", [(0, low, ""), (40, high, "suave"), (100, low, "suave")])


# --- Andar ------------------------------------------------------------------------------------
def run(body):
    """Pernas da corrida do agente 1; o rifle vai atravessado no peito, balançando pouco."""
    result = []
    for frame in range(chibi.RUN_FRAMES + 1):
        a = math.tau * (frame - chibi.STANCE_FRAMES / 2) / chibi.RUN_FRAMES
        base, reach, bob = chibi.run_key(body, frame), math.cos(a + 0.65), math.cos(2 * a - 0.5)
        p = pose(**{k: base[k] for k in ("quadril", "bacia", "cabeca", "pe_d", "pe_e")})
        p["tronco"] = (-14 - 9 * reach, base["tronco"][1], base["tronco"][2])
        p["arma"] = (
            (0.130 + 0.018 * reach, 0.230, 0.352 - 0.014 * bob),
            (-0.80 - 0.05 * reach, 0.55, 0.06 + 0.05 * reach),
            0.0,
            HOLD,
            0.0,
        )
        result.append(snap(body, p, "run", frame))
    return result


WALK_FRAMES = 30
WALK_STANCE = 18
WALK_SPEED = 0.25  # move_multiplier de data/attack_sniper.tres
WALK_FRONT = 0.215  # onde a ponta do pé pisa


def walk_foot(body, side, frame):
    """(frente, altura, inclinação) do tornozelo: apoio longo, passo rente ao chão."""
    gap = body.rest[side + "_Foot"].translation - body.rest[side + "_ToeBase"].translation
    back, high = gap.y, gap.z

    def planted(step):
        tilt = 34.0 * max(step / WALK_STANCE - 0.5, 0.0) ** 1.5 * 2.83
        a = math.radians(tilt)
        toe = WALK_FRONT - chibi.FOOT_STEP * WALK_SPEED * step
        return (
            toe - back * math.cos(a) + high * math.sin(a),
            back * math.sin(a) + high * math.cos(a) - high,
            tilt,
        )

    if frame <= WALK_STANCE:
        return planted(frame)
    last, first = planted(WALK_STANCE), planted(0)
    middle = ((last[0] + first[0]) / 2, 0.050, 14.0)
    path = [(0.0, last), (0.45, middle), (0.85, (first[0] + 0.004, 0.016, -6.0)), (1.0, first)]
    return chibi.spline(path, (frame - WALK_STANCE) / (WALK_FRAMES - WALK_STANCE))


def run_aim(body):
    """Andar mirando, no passo lento do sniper. O nome é o que o jogo já usa."""
    result = []
    for frame in range(WALK_FRAMES + 1):
        a = math.tau * (frame - WALK_STANCE / 2) / WALK_FRAMES
        right = walk_foot(body, "R", frame % WALK_FRAMES)
        left = walk_foot(body, "L", (frame + WALK_FRAMES // 2) % WALK_FRAMES)
        p = {
            **AIM,
            "quadril": (0.010 * math.cos(a), 0.0, -0.040 + 0.005 * math.cos(2 * a)),
            "tronco": (-34 - 2.0 * math.cos(a), 6 + 1.0 * math.cos(2 * a - 0.6), 1.5 * math.cos(a)),
            "arma": (
                (0.122 + 0.004 * math.cos(a), 0.125, 0.411 + 0.005 * math.cos(2 * a - 0.6)),
                (-0.02 + 0.015 * math.cos(a), 1, 0.010 * math.cos(2 * a)),
                0.0,
                HOLD,
                0.0,
            ),
            "pe_d": (0.070, right[0], right[1], -6, right[2]),
            "pe_e": (-0.070, left[0], left[1], 6, left[2]),
        }
        result.append(snap(body, p, "run_aim", frame))
    return result


def lay_rifle(body, poses, start=14, end=28):
    """Na morte do agente 1 a mão termina apontada para baixo; o rifle comprido entraria no chão."""
    for frame in range(start + 1, len(poses)):
        t = chibi.EASE["suave"](min((frame - start) / (end - start), 1.0))
        body.clear()
        for name, (place, turn) in poses[frame].items():
            body.basis[name] = Matrix.LocRotScale(place, turn, None)
        body.cache = {}
        body.hand("R", Vector((-0.8, -0.6, 0.04)), Vector((0, 0, -1)), 0.95)
        for name in body.rest:
            if name.startswith("R_") and any(k in name for k in ("Hand", "Thumb", *chibi.FINGERS)):
                place, turn = poses[frame][name]
                goal = body.basis[name].to_quaternion()
                if goal.dot(turn) < 0:
                    goal.negate()
                poses[frame][name] = [place, turn.slerp(goal, t)]
    for pose in poses:  # e em nenhum momento da queda a boca do cano passa do chão
        body.clear()
        for name, (place, turn) in pose.items():
            body.basis[name] = Matrix.LocRotScale(place, turn, None)
        body.cache = {}
        spin = body.at("R_Hand").to_quaternion() @ body.rest["R_Hand"].to_quaternion().inverted()
        way = spin @ Vector((-1, 0, 0))
        lowest = (0.035 - body.head("R_Hand").z) / 0.52
        if way.z < lowest:
            flat = Vector((way.x, way.y, 0)).normalized() * math.sqrt(1 - lowest**2)
            body.spin("R_Hand", way.rotation_difference(flat + Vector((0, 0, lowest))))
            pose["R_Hand"][1] = body.basis["R_Hand"].to_quaternion()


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


# --- Agente 4: as mesmas poses, com tiro automático e passo mais rápido --------------------------
AUTO_KICK = {
    **AIM,
    "tronco": (-36, 3.5, 0),
    "cabeca": (-2, 3, 4),
    "arma": ((0.124, 0.108, 0.415), (0.0, 1, 0.045), 0.0, HOLD, 0.0),
}


def shoot_auto(body):
    """Um tiro da rajada: 8 quadros (data/attack_rifle.tres); o jogo recomeça a cada tiro."""
    return frames(body, "shoot", [(0, AIM, ""), (1, AUTO_KICK, "sai"), (8, AIM, "suave")])


def run_aim_fast(body):
    """Pernas do agente 1 mirando; rifle no ombro."""
    result, frames_total = [], chibi.RUN_FRAMES
    for frame in range(frames_total + 1):
        a = math.tau * (frame - chibi.AIM_STANCE_FRAMES / 2) / frames_total
        legs = (chibi.AIM_SPEED, chibi.AIM_STANCE_FRAMES)
        right = chibi.run_foot(body, "R", frame % frames_total, *legs)
        left = chibi.run_foot(body, "L", (frame + frames_total // 2) % frames_total, *legs)
        p = {
            **AIM,
            "quadril": (0.008 * math.cos(a), 0.0, -0.036 - 0.008 * math.cos(2 * a)),
            "pe_d": (0.066, right[0], right[1], -6, right[2]),
            "pe_e": (-0.066, left[0], left[1], 6, left[2]),
        }
        result.append(snap(body, p, "run_aim", frame))
    return result


def reload_auto(body):
    """Pente inteiro: 120 quadros (data/weapon_rifle.tres)."""
    return reload(body, 48)


MADE_AUTO = {**MADE, "shoot": shoot_auto, "run_aim": run_aim_fast, "reload": reload_auto}
