"""O que os agentes de folga fazem quando saem do lugar: andar, beber demais, discutir, brigar.

Entra em anim_clube.py. Medidas do corpo: perna de 0,235 (0,33 m no jogo), por isso o passo curto
e ligeiro. Passo de gente: 60% do ciclo com o pé no chão e o braço sempre rente ao corpo.

Clipes com `RAIZ` andam: o jogo leva a origem do corpo pelo mesmo trecho (ver BodyMoves no jogo) e
os pés, aqui, descontam esse caminho, para não deslizar.
"""

import math

import anim_chibi as chibi

# Um passo completo (dois pés) anda isto, em unidades do modelo; no jogo, vezes 1,4.
STRIDE = 0.46
WALK_FRAMES = 44
STANCE = 0.6
# Descer do banco e subir nele: a origem anda HOP do centro do banco, entre estes quadros.
HOP = 0.62 / 1.4
HOP_FROM, HOP_TO = 8, 26


def ease(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def hang(side, front=0.0, high=0.290, out=0.165, grip=0.35):
    """Mão solta ao lado da coxa. `side`: 1 direita, -1 esquerda."""
    return ((out * side, front, high), (-0.05 * side, 0.18 + front * 2.5, -1), (-side, 0.1, 0), grip)


ELBOWS = {"cotovelo_d": (0.35, -1.0, -0.1), "cotovelo_e": (0.35, -1.0, -0.1)}
REST = chibi.pose(
    mundo=0.0, quadril=(0, 0, -0.012), tronco=(0, 3, 0), cabeca=(0, 2, 0),
    mao_d=hang(1), mao_e=hang(-1), pe_d=(0.075, 0.0, 0.0, -12), pe_e=(-0.075, 0.012, 0.0, 12), **ELBOWS)


def fist(d, f, c, fingers=(-0.2, 1, 0.05), palm=(-1, 0, 0), grip=0.95):
    return ((d, f, c), fingers, palm, grip)


def other(d, f, c, fingers=(0.2, 1, 0.05), palm=(1, 0, 0), grip=0.95):
    return ((d, f, c), fingers, palm, grip)


def mirror(p):
    """A mesma pose do outro lado."""
    def hand(h):
        (d, f, c), (a, b, e), (x, y, z), g = h
        return ((-d, f, c), (-a, b, e), (-x, y, z), g)

    def foot(q):
        return (-q[0], q[1], q[2], -q[3], *q[4:])

    def tilt(t):
        return (-t[0], t[1], -t[2])

    out = dict(p)
    out["quadril"] = (-p["quadril"][0], *p["quadril"][1:])
    for key in ("bacia", "tronco", "cabeca"):
        out[key] = tilt(p[key])
    out["mao_d"], out["mao_e"] = hand(p["mao_e"]), hand(p["mao_d"])
    out["pe_d"], out["pe_e"] = foot(p["pe_e"]), foot(p["pe_d"])
    out["cotovelo_d"], out["cotovelo_e"] = p["cotovelo_e"], p["cotovelo_d"]
    return out


def flipped(make):
    """O clipe espelhado."""
    def made(body):
        return chibi.frames(body, [(f, mirror(p), how) for f, p, how in make(None)])
    return made


def told(make):
    def made(body):
        return chibi.frames(body, make(body))
    return made


def cycle(body, make, count):
    """Laço por função do quadro. O último repete o primeiro."""
    result, worst = [], 0.0
    for frame in range(count + 1):
        worst = max(worst, chibi.apply(body, make(frame / count)))
        result.append(chibi.snapshot(body))
    print(f"  laço de {count}: maior erro de alcance do pé {worst:.4f}")
    return result


# --- Andar ------------------------------------------------------------------------------------
TOE, SOLE = 0.094, 0.046  # do tornozelo à ponta do pé: à frente e abaixo
HEEL = 0.030  # do tornozelo ao calcanhar, para trás


def foot(t, step=STRIDE, lift=0.034, roll=40.0, strike=14.0):
    """(frente, altura, inclinação) do tornozelo na fração `t` do ciclo; 0 é o calcanhar tocando.

    No apoio o pé está parado no chão: a origem é que anda `step` por ciclo."""
    start = STANCE * step * 0.5 + 0.004

    def planted(u):
        at = start - step * u
        if u < 0.09:  # rola do calcanhar até a planta
            a = math.radians(strike * (1 - u / 0.09))
            return (at - HEEL + HEEL * math.cos(a) - SOLE * math.sin(a) * 0.4, HEEL * math.sin(a), -math.degrees(a))
        if u < 0.33:
            return (at, 0.0, 0.0)
        a = math.radians(roll * ((u - 0.33) / (STANCE - 0.33)) ** 1.5)  # rola na ponta
        return (at + TOE - TOE * math.cos(a) + SOLE * math.sin(a), TOE * math.sin(a) + SOLE * (math.cos(a) - 1),
                math.degrees(a))

    if t <= STANCE:
        return planted(t)
    a, b = planted(STANCE), planted(0.0)
    path = [(0.0, a), (0.3, (chibi.mix(a[0], b[0], 0.26), a[1] + lift * 0.45, roll * 0.95)),
            (0.62, (chibi.mix(a[0], b[0], 0.68), lift, 2.0)), (1.0, b)]
    return chibi.spline(path, (t - STANCE) / (1 - STANCE))


def walk_pose(t, step=STRIDE, swing=1.0, low=-0.021):
    a = math.tau * t
    right, left = foot(t % 1.0, step), foot((t + 0.5) % 1.0, step)
    reach = math.cos(a)  # 1 = pé direito na frente
    over = math.sin(a)  # 1 = peso na perna direita
    bob = -math.cos(2 * a)  # sobe quando as pernas se cruzam
    # O braço vai com a perna do outro lado, um pouco atrasado; dobra na frente e estica atrás.
    late = math.cos(a - 0.35)

    def arm(side, way):
        front = 0.012 + 0.082 * way * swing
        return hang(side, front, 0.288 + 0.030 * max(way, 0) ** 2 + 0.006 * max(-way, 0), 0.160 - 0.012 * max(way, 0))

    return chibi.pose(
        quadril=(0.013 * over, 0.004, low + 0.008 * bob), bacia=(7 * reach, 2, 3.0 * over),
        tronco=(-13 * reach, 3.5 + 1.0 * bob, -4.0 * over), cabeca=(-1.5 * reach, 2 - 1.2 * bob, -0.8 * over),
        mao_d=arm(1, -late), mao_e=arm(-1, late),
        pe_d=(0.052, right[0], right[1], -7, right[2]), pe_e=(-0.052, left[0], left[1], 7, left[2]), **ELBOWS)


def walk(body):
    return cycle(body, walk_pose, WALK_FRAMES)


def walk_mop(body):
    """Esfregão no ombro direito: a mão de baixo na frente, a de cima junto do ombro."""
    def make(t):
        p = walk_pose(t, swing=0.0)
        sway = 0.006 * math.cos(2 * math.tau * t)
        return {**p, "tronco": (-5 * math.cos(math.tau * t), 3, -3.0 * math.sin(math.tau * t)),
                "mao_e": other(0.055, 0.170, 0.385 + sway, (0.8, 0.8, 0.1), (0.6, -0.8, 0), 0.95),
                "mao_d": fist(0.125, 0.115, 0.500 + sway, (-0.5, 0.8, 0.5), (-1, -0.4, 0), 0.95)}
    return cycle(body, make, WALK_FRAMES)


def stagger(body):
    """Quatro passos desiguais: o tronco cai para um lado, os pés correm atrás e cruzam."""
    side = [(0.020, -0.125), (0.020, 0.030), (0.120, -0.015), (0.045, -0.100)]

    def make(t):
        u = (2 * t) % 1.0
        first = t < 0.5
        p = walk_pose(u, step=0.36, swing=0.55, low=-0.030)
        a = math.tau * t
        # Cada pé pousa num lugar: largo, cruzado, largo. Troca de lugar só no ar.
        now, after = (side[0], side[2]) if first else (side[2], side[0])
        right = chibi.mix(now[0], after[0], ease((u - STANCE) / (1 - STANCE)))
        v = (u + 0.5) % 1.0
        half = (t + 0.25) % 1.0 < 0.5
        now, after = (side[1], side[3]) if half else (side[3], side[1])
        left = chibi.mix(now[1], after[1], ease((v - STANCE) / (1 - STANCE)))
        lean = math.sin(a + 0.4)
        nod = math.sin(2 * a + 0.9)
        r, l = p["pe_d"], p["pe_e"]
        return {**p, "quadril": (0.034 * lean, 0.010 * nod, p["quadril"][2] - 0.008),
                "bacia": (p["bacia"][0] + 8 * math.cos(a), 4, 7 * lean),
                "tronco": (p["tronco"][0] - 10 * math.cos(a), 11 + 7 * nod, 11 * math.sin(a - 0.5)),
                "cabeca": (14 * math.sin(a - 0.9), 13 + 12 * math.sin(2 * a - 0.2), 16 * math.sin(a - 1.1)),
                "mao_d": hang(1, 0.035 + 0.05 * math.cos(a), 0.318 + 0.022 * max(lean, 0), 0.178 + 0.030 * max(lean, 0), 0.25),
                "mao_e": hang(-1, 0.030 - 0.05 * math.cos(a), 0.318 + 0.022 * max(-lean, 0), 0.178 + 0.030 * max(-lean, 0), 0.25),
                "pe_d": (right, *r[1:]), "pe_e": (left, *l[1:])}
    return cycle(body, make, 104)


def stand(_body):
    left = {**REST, "quadril": (-0.018, 0, -0.016), "bacia": (4, 0, -3), "tronco": (3, 3, 4), "cabeca": (14, 1, -2)}
    right = {**REST, "quadril": (0.018, 0, -0.016), "bacia": (-4, 0, 3), "tronco": (-3, 4, -4), "cabeca": (-12, 3, 2)}
    return [(0, REST, ""), (50, left, "suave"), (90, left, "linear"), (140, right, "suave"), (175, right, "linear"),
            (210, REST, "suave")]


def sway(_body):
    """Bêbado parado: os pés fincados e o corpo rodando em volta deles."""
    keys = []
    for i in range(9):
        a = math.tau * i / 8
        keys.append((i * 16, {**REST, "quadril": (0.034 * math.sin(a), 0.020 * math.cos(a), -0.030),
                              "bacia": (0, 3 * math.cos(a), 7 * math.sin(a)), "tronco": (6 * math.cos(a), 10 + 8 * math.cos(a), 8 * math.sin(a - 0.6)),
                              "cabeca": (10 * math.sin(a), 14 + 10 * math.cos(a - 0.7), 14 * math.sin(a - 1.0)),
                              "mao_d": hang(1, 0.030, 0.310, 0.185, 0.2), "mao_e": hang(-1, 0.030, 0.310, 0.185, 0.2),
                              "pe_d": (0.095, -0.02, 0, -16), "pe_e": (-0.095, 0.03, 0, 14)}, "linear"))
    return keys


# --- Banco ------------------------------------------------------------------------------------
def root(frame):
    """Quanto a origem já andou, no quadro."""
    return HOP * ease((frame - HOP_FROM) / (HOP_TO - HOP_FROM))


def on_ground(frame, p, hip, right, left):
    """`hip`, `right`, `left` contados do banco; tira o que a origem já andou."""
    r = root(frame)
    q, pr, pl = p["quadril"], p["pe_d"], p["pe_e"]
    return {**p, "quadril": (q[0], hip - r, q[2]), "pe_d": (pr[0], right - r, *pr[2:]), "pe_e": (pl[0], left - r, *pl[2:])}


def hop_keys(sit):
    knees = {**sit, "bacia": (0, 6, 0), "tronco": (0, 26, 0), "cabeca": (0, 12, 0),
             "mao_d": ((0.115, 0.130, 0.335), (-0.1, 1, -0.6), (0, -0.5, -1), 0.4),
             "mao_e": ((-0.115, 0.130, 0.335), (0.1, 1, -0.6), (0, -0.5, -1), 0.4),
             "pe_d": (0.080, 0, 0.030, -10, 8), "pe_e": (-0.080, 0, 0.012, 10)}
    rise = chibi.pose(mundo=0.0, quadril=(-0.01, 0, -0.050), bacia=(0, 12, 0), tronco=(4, 24, -2), cabeca=(0, 6, 0),
                      mao_d=hang(1, 0.05, 0.320), mao_e=hang(-1, 0.06, 0.320),
                      pe_d=(0.075, 0, 0.0, -10, 10), pe_e=(-0.075, 0, 0.0, 10), **ELBOWS)
    step = chibi.pose(mundo=0.0, quadril=(-0.016, 0, -0.026), bacia=(-6, 5, -3), tronco=(8, 10, 3), cabeca=(2, 3, 0),
                      mao_d=hang(1, -0.02), mao_e=hang(-1, 0.07, 0.305),
                      pe_d=(0.070, 0, 0.030, -8, 18), pe_e=(-0.070, 0, 0.0, 9), **ELBOWS)
    return [(0, sit, ""), (8, on_ground(8, knees, 0.010, 0.145, 0.165), "suave"),
            (17, on_ground(17, rise, 0.170, 0.150, 0.180), "suave"),
            (25, on_ground(25, step, 0.360, 0.330, 0.440), "suave"),
            (34, on_ground(34, REST, HOP, HOP, HOP + 0.012), "suave")]


def of_sit(sit):
    """Os clipes de banco, a partir da pose sentada do clube."""
    lap_d, lap_e = sit["mao_d"], sit["mao_e"]

    def hop_off(_body):
        return hop_keys(sit)

    def hop_on(_body):
        """De costas para o banco: recua, senta e assenta o peso."""
        n = 34
        # A origem volta pelo mesmo trecho, então as chaves são as da descida, de trás para a frente.
        back = [(n - f, p) for f, p, _ in reversed(hop_keys(sit))]
        heavy = {**sit, "quadril": (0, -0.030, -0.048), "tronco": (0, 15, 0), "cabeca": (0, 9, 0)}
        keys = [(f, p, "suave") for f, p in back[:-1]] + [(n, heavy, "suave"), (n + 16, sit, "suave")]
        return keys

    def swivel(_body):
        """Vira no banco: junta os pés no ar e empurra com o quadril."""
        push = {**sit, "bacia": (9, 2, 4), "tronco": (14, 12, 3), "cabeca": (20, 6, 0), "pe_d": (0.055, 0.120, 0.095, -4),
                "pe_e": (-0.055, 0.110, 0.088, 4), "mao_d": ((0.125, 0.085, 0.330), (-0.1, 1, -0.4), (0, -0.4, -1), 0.4),
                "mao_e": ((-0.125, 0.085, 0.330), (0.1, 1, -0.4), (0, -0.4, -1), 0.4)}
        return [(0, sit, ""), (12, push, "suave"), (22, push, "linear"), (34, sit, "suave")]

    def sit_gulp(_body):
        """Vira o copo inteiro, limpa a boca e bate o copo na perna."""
        hold = {**sit, "mao_d": fist(0.135, 0.215, 0.425)}
        up = {**hold, "mao_d": fist(0.045, 0.205, 0.600, (-0.6, 1, 0.0), (-1, 0, 0.4)), "cabeca": (0, -8, 0), "tronco": (0, 0, 0)}
        tip = {**up, "mao_d": fist(0.030, 0.175, 0.668, (-0.7, 1, -0.6), (-1, 0, 0.9)), "cabeca": (0, -34, 0), "tronco": (0, -13, 0)}
        glug = {**tip, "cabeca": (0, -40, 0), "tronco": (0, -16, 0)}
        slam = {**hold, "mao_d": fist(0.150, 0.225, 0.375), "tronco": (4, 20, 3), "cabeca": (3, 18, 4)}
        burp = {**hold, "tronco": (-3, 4, -3), "cabeca": (-6, -12, -6)}
        return [(0, hold, ""), (18, up, "suave"), (30, tip, "suave"), (40, glug, "suave"), (48, tip, "suave"), (56, glug, "suave"),
                (64, tip, "suave"), (74, slam, "entra"), (88, slam, "linear"), (100, burp, "suave"), (112, burp, "linear"),
                (132, hold, "suave")]

    def sit_woozy(_body):
        keys = []
        for i in range(9):
            a = math.tau * i / 8
            keys.append((i * 18, {**sit, "tronco": (5 * math.cos(a), 14 + 9 * math.cos(a), 12 * math.sin(a)),
                                  "bacia": (0, 0, 4 * math.sin(a)),
                                  "cabeca": (12 * math.sin(a), 18 + 13 * math.cos(a - 0.6), 18 * math.sin(a - 0.8)),
                                  "mao_d": ((0.120, 0.130, 0.342), (-0.25, 1, -0.4), (0, -0.2, -1), 0.3),
                                  "mao_e": ((-0.055, 0.165, 0.400), (0.9, 0.5, -0.1), (0.2, -1, 0), 0.3)}, "linear"))
        return keys

    def sit_argue(_body):
        """Dedo em riste, inclinado para o outro."""
        base = {**sit, "tronco": (0, 17, 0), "cabeca": (0, 6, 0), "mao_e": ((-0.120, 0.125, 0.345), (0.2, 1, -0.4), (0, -0.4, -1), 0.7)}
        out = {**base, "mao_d": ((0.080, 0.285, 0.470), (-0.1, 1, 0.1), (-1, 0, 0), 0.62), "tronco": (9, 23, 0), "cabeca": (4, 3, 5)}
        back = {**base, "mao_d": ((0.130, 0.205, 0.510), (-0.1, 1, 0.55), (-1, 0, 0), 0.62), "tronco": (-2, 14, 0), "cabeca": (-3, 8, -4)}
        return [(0, back, ""), (10, out, "entra"), (18, back, "sai"), (28, out, "entra"), (36, back, "sai"), (46, out, "entra"),
                (66, out, "linear"), (84, back, "suave")]

    def sit_shrug(_body):
        """Mãos para cima, palmas abertas: e daí?"""
        wide = {**sit, "mao_d": ((0.215, 0.165, 0.440), (0.7, 1, 0.15), (0, -0.2, 1), 0.1),
                "mao_e": ((-0.215, 0.165, 0.440), (-0.7, 1, 0.15), (0, -0.2, 1), 0.1), "tronco": (0, 0, 0), "cabeca": (8, -5, 9)}
        no = {**wide, "cabeca": (-16, 2, -4), "tronco": (-4, 5, 0)}
        no2 = {**wide, "cabeca": (16, 2, 4), "tronco": (4, 5, 0)}
        push = {**sit, "mao_d": ((0.120, 0.250, 0.455), (0.0, 1, 0.8), (-0.2, 1, 0.2), 0.1), "tronco": (6, 15, 0), "cabeca": (2, 6, -5)}
        return [(0, sit, ""), (12, wide, "sai"), (24, no, "suave"), (34, no2, "suave"), (46, wide, "suave"), (60, push, "entra"),
                (76, push, "linear"), (92, sit, "suave")]

    def sit_watch(_body):
        """Virado para a confusão, cotovelos nos joelhos."""
        a = {**sit, "tronco": (0, 24, 0), "cabeca": (0, -4, 0), "mao_d": ((0.060, 0.205, 0.385), (-0.8, 0.8, 0), (-0.2, -0.3, -1), 0.5),
             "mao_e": ((-0.050, 0.200, 0.375), (0.8, 0.8, 0), (0.2, -0.3, -1), 0.5)}
        b = {**a, "tronco": (5, 19, 3), "cabeca": (7, -8, 5)}
        c = {**a, "tronco": (-5, 27, -2), "cabeca": (-6, -2, -5)}
        return [(0, a, ""), (34, b, "suave"), (62, b, "linear"), (96, c, "suave"), (124, c, "linear"), (150, a, "suave")]

    def sit_toast(_body):
        hold = {**sit, "mao_d": fist(0.135, 0.215, 0.425)}
        clink = {**hold, "mao_d": fist(0.085, 0.300, 0.610, (-0.1, 1, 0.25)), "tronco": (7, 13, 0), "cabeca": (0, -6, 0)}
        hit = {**clink, "mao_d": fist(0.070, 0.318, 0.628, (-0.15, 1, 0.3)), "tronco": (9, 16, 0)}
        sip = {**hold, "mao_d": fist(0.045, 0.205, 0.600, (-0.6, 1, -0.15), (-1, 0, 0.45)), "cabeca": (0, -20, 0), "tronco": (0, -4, 0)}
        return [(0, hold, ""), (24, clink, "suave"), (32, hit, "entra"), (40, clink, "sai"), (54, clink, "linear"), (72, sip, "suave"),
                (98, sip, "linear"), (124, hold, "suave")]

    def sit_sleep(_body):
        """Queixo no peito; vai tombando devagar, dá um tranco e recomeça."""
        a = {**sit, "tronco": (0, 17, 2), "cabeca": (4, 34, 6), "mao_d": lap_d, "mao_e": lap_e}
        air = {**a, "tronco": (0, 11, 3), "cabeca": (4, 29, 7)}
        tilt = {**a, "bacia": (0, 0, 5), "tronco": (-3, 20, 17), "cabeca": (6, 36, 26)}
        jerk = {**a, "tronco": (2, 8, -3), "cabeca": (0, 18, -3)}
        return [(0, a, ""), (45, air, "suave"), (95, a, "suave"), (140, air, "suave"), (235, tilt, "suave"), (243, jerk, "sai"),
                (262, jerk, "linear"), (300, a, "suave")]

    def sit_wake(_body):
        a = {**sit, "tronco": (0, 17, 2), "cabeca": (4, 34, 6)}
        jump = {**sit, "quadril": (0, -0.020, -0.018), "tronco": (0, -9, 0), "cabeca": (0, -14, 0),
                "mao_d": ((0.190, 0.165, 0.430), (0.2, 1, 0.5), (0, 0.2, -1), 0.1), "mao_e": ((-0.190, 0.165, 0.430), (-0.2, 1, 0.5), (0, 0.2, -1), 0.1),
                "pe_d": (0.095, 0.130, 0.100, -12), "pe_e": (-0.095, 0.130, 0.100, 12)}
        look = {**sit, "tronco": (14, 4, 0), "cabeca": (34, 0, 0)}
        look2 = {**sit, "tronco": (-14, 4, 0), "cabeca": (-34, 0, 0)}
        rub = {**sit, "mao_d": fist(0.050, 0.185, 0.640, (-0.7, 0.3, 0.7), (-0.4, -1, 0), 0.8), "cabeca": (4, 12, 4)}
        return [(0, a, ""), (5, jump, "sai"), (14, jump, "linear"), (26, look, "suave"), (36, look, "linear"), (50, look2, "suave"),
                (60, look2, "linear"), (78, rub, "suave"), (86, {**rub, "mao_d": fist(0.075, 0.185, 0.632, (-0.7, 0.3, 0.7), (-0.4, -1, 0), 0.8)}, "suave"),
                (94, rub, "suave"), (118, sit, "suave")]

    return {name: told(make) for name, make in {
        "hop_off": hop_off, "hop_on": hop_on, "swivel": swivel, "sit_gulp": sit_gulp, "sit_woozy": sit_woozy, "sit_argue": sit_argue,
        "sit_shrug": sit_shrug, "sit_watch": sit_watch, "sit_toast": sit_toast, "sit_sleep": sit_sleep, "sit_wake": sit_wake}.items()}


# --- Passar mal -------------------------------------------------------------------------------
BENT = {**REST, "mundo": 1.0, "quadril": (0, -0.075, -0.062), "bacia": (0, 26, 0), "tronco": (0, 38, 0), "cabeca": (0, 46, 0),
        "mao_d": ((0.110, 0.075, 0.215), (-0.1, 1, -0.75), (-0.3, -0.5, -1), 0.4),
        "mao_e": ((-0.110, 0.085, 0.215), (0.1, 1, -0.75), (0.3, -0.5, -1), 0.4),
        "pe_d": (0.105, -0.010, 0, -18), "pe_e": (-0.105, 0.030, 0, 18), "cotovelo_d": (1.0, -0.5, 0.2), "cotovelo_e": (1.0, -0.5, 0.2)}
# Quadros em que sai o jato; o jogo lê os mesmos em levels/base/routine/events/vomit_event.gd.
HEAVES = (58, 92, 122)


def vomit(_body):
    gag = {**REST, "mundo": 0.4, "quadril": (0, -0.01, -0.035), "tronco": (0, 20, 0), "cabeca": (0, 14, 0),
           "mao_d": fist(0.020, 0.175, 0.625, (-0.9, 0.2, 0.3), (-0.2, -1, 0), 0.25), "mao_e": other(-0.030, 0.150, 0.390, (0.9, 0.3, 0), (0.2, -1, 0), 0.3)}
    gulp = {**gag, "tronco": (0, 30, 0), "cabeca": (0, 22, 0), "quadril": (0, -0.02, -0.048)}
    heave = {**BENT, "quadril": (0, -0.085, -0.082), "tronco": (0, 50, 0), "cabeca": (0, 40, 0)}
    pull = {**BENT, "quadril": (0, -0.066, -0.048), "tronco": (0, 27, 0), "cabeca": (0, 50, 0)}
    keys = [(0, REST, ""), (12, gag, "sai"), (20, gulp, "entra"), (28, gag, "sai"), (36, gulp, "entra"), (50, pull, "suave")]
    for at in HEAVES:
        keys += [(at, heave, "entra"), (at + 14, heave, "linear"), (at + 24, pull, "suave")]
    return keys + [(166, BENT, "suave"), (184, {**BENT, "tronco": (0, 33, 0)}, "suave"), (206, BENT, "suave")]


def wipe(_body):
    """Endireita devagar e limpa a boca no braço."""
    half = {**REST, "tronco": (0, 22, 3), "cabeca": (0, 22, 4), "quadril": (0, -0.03, -0.035)}
    arm = {**REST, "tronco": (8, 9, 2), "cabeca": (-14, 6, 0), "mao_d": fist(-0.050, 0.180, 0.600, (-1, 0.3, 0.1), (0, -1, 0), 0.8)}
    drag = {**arm, "cabeca": (16, 6, 0), "mao_d": fist(0.045, 0.185, 0.600, (-1, 0.4, 0.1), (0, -1, 0), 0.8)}
    return [(0, BENT, ""), (26, half, "suave"), (44, arm, "suave"), (58, drag, "suave"), (66, drag, "linear"), (88, REST, "suave")]


# --- Discussão e briga ------------------------------------------------------------------------
GUARD = chibi.pose(
    mundo=0.0, quadril=(0, 0, -0.036), bacia=(-8, 3, 0), tronco=(-10, 9, 0), cabeca=(0, 6, 0),
    mao_d=fist(0.115, 0.170, 0.545, (-0.3, 0.8, 0.6), (-1, 0, 0.1)), mao_e=other(-0.090, 0.225, 0.555, (0.3, 0.8, 0.6), (1, 0, 0.1)),
    pe_d=(0.090, -0.070, 0, -24), pe_e=(-0.080, 0.060, 0, 8), cotovelo_d=(0.35, -0.6, -1), cotovelo_e=(0.35, -0.6, -1))


def argue_point(_body):
    base = {**REST, "quadril": (0, 0.010, -0.022), "tronco": (0, 13, 0), "cabeca": (0, 0, 0), "pe_e": (-0.075, 0.075, 0, 8), "pe_d": (0.080, -0.055, 0, -20),
            "mao_e": hang(-1, -0.01, 0.300, 0.150, 0.9)}
    out = {**base, "quadril": (0, 0.032, -0.030), "tronco": (12, 21, 0), "cabeca": (5, -5, 6), "mao_d": fist(0.045, 0.275, 0.535, (-0.1, 1, 0.12), (-1, 0, 0), 0.6)}
    back = {**base, "mao_d": fist(0.110, 0.195, 0.560, (-0.1, 1, 0.7), (-1, 0, 0), 0.6), "tronco": (-4, 10, 0), "cabeca": (-4, 5, -4)}
    return [(0, back, ""), (9, out, "entra"), (17, back, "sai"), (26, out, "entra"), (34, back, "sai"), (43, out, "entra"), (64, out, "linear"),
            (74, {**out, "cabeca": (-8, -2, -6)}, "suave"), (84, out, "suave"), (100, back, "suave")]


def argue_yell(_body):
    """Peito para a frente, mãos baixas e abertas, cabeça que não."""
    base = {**REST, "quadril": (0, 0.020, -0.020), "tronco": (0, 4, 0), "cabeca": (0, -4, 0), "pe_e": (-0.085, 0.050, 0, 14), "pe_d": (0.085, -0.030, 0, -16)}
    open_ = {**base, "mao_d": fist(0.205, 0.120, 0.395, (0.6, 1, 0.1), (0, 0.1, 1), 0.1), "mao_e": other(-0.205, 0.120, 0.395, (-0.6, 1, 0.1), (0, 0.1, 1), 0.1),
             "quadril": (0, 0.036, -0.018), "tronco": (0, -4, 0), "cabeca": (0, 2, 0)}
    no, yes = {**open_, "cabeca": (18, 4, 3)}, {**open_, "cabeca": (-18, 4, -3)}
    chest = {**base, "mao_d": fist(0.040, 0.150, 0.455, (-0.9, 0.3, 0.2), (-0.2, -1, 0), 0.3), "tronco": (6, 6, 0), "cabeca": (0, -7, 4)}
    return [(0, base, ""), (12, open_, "sai"), (22, no, "suave"), (32, yes, "suave"), (42, no, "suave"), (54, open_, "suave"), (66, chest, "entra"),
            (72, {**chest, "tronco": (6, 2, 0)}, "sai"), (78, chest, "entra"), (100, base, "suave")]


def shove(_body):
    """Contato no quadro 14."""
    load = {**GUARD, "quadril": (0, -0.030, -0.052), "tronco": (0, 2, 0), "cabeca": (0, 6, 0),
            "mao_d": fist(0.095, 0.120, 0.500, (-0.1, 0.5, 1), (0, 1, 0.1), 0.15), "mao_e": other(-0.095, 0.120, 0.500, (0.1, 0.5, 1), (0, 1, 0.1), 0.15)}
    push = {**load, "quadril": (0, 0.062, -0.050), "bacia": (0, 9, 0), "tronco": (0, 23, 0), "cabeca": (0, -2, 0), "pe_e": (-0.080, 0.125, 0, 8), "pe_d": (0.090, -0.070, 0.022, -20, 24),
            "mao_d": fist(0.085, 0.285, 0.500, (-0.1, 0.7, 1), (0, 1, 0.1), 0.1), "mao_e": other(-0.085, 0.285, 0.500, (0.1, 0.7, 1), (0, 1, 0.1), 0.1)}
    return [(0, REST, ""), (9, load, "sai"), (14, push, "entra"), (20, push, "linear"), (36, GUARD, "suave")]


def shoved(_body):
    """Recebe no quadro 14 e recua (o jogo leva a origem para trás do 14 ao 38)."""
    jolt = {**REST, "quadril": (0, -0.055, -0.040), "bacia": (0, -10, 0), "tronco": (0, -19, 0), "cabeca": (0, 14, 0),
            "mao_d": hang(1, 0.13, 0.380, 0.190, 0.1), "mao_e": hang(-1, 0.13, 0.380, 0.190, 0.1), "pe_d": (0.085, -0.090, 0.030, -10, 0), "pe_e": (-0.080, 0.110, 0, 8, -10)}
    trip = {**jolt, "quadril": (0, -0.030, -0.052), "tronco": (6, 9, 4), "cabeca": (0, 16, 0), "pe_d": (0.090, 0.040, 0, -12), "pe_e": (-0.080, -0.090, 0.025, 8, 14)}
    return [(0, REST, ""), (13, REST, "linear"), (18, jolt, "sai"), (28, trip, "suave"), (38, {**GUARD, "tronco": (-4, 14, 0)}, "suave"), (52, GUARD, "suave")]


def punch(_body):
    """Direto de direita: o corpo arma, vira e o pé de trás empurra. Contato no quadro 15."""
    wind = {**GUARD, "quadril": (0.014, -0.032, -0.046), "bacia": (-22, 0, 0), "tronco": (-34, 4, 5), "cabeca": (-2, 6, 0), "mao_d": fist(0.205, 0.035, 0.520, (0.1, 1, 0.1))}
    hit = {**GUARD, "quadril": (-0.006, 0.066, -0.056), "bacia": (14, 6, 0), "tronco": (28, 14, -4), "cabeca": (2, 8, -3), "pe_e": (-0.080, 0.120, 0, 8), "pe_d": (0.090, -0.070, 0.024, -26, 26),
           "mao_d": fist(0.060, 0.268, 0.610, (-0.1, 1, 0.05), (-0.4, 0, -1)), "mao_e": other(-0.120, 0.120, 0.530, (0.4, 0.7, 0.6))}
    go = {**hit, "tronco": (38, 15, -6), "mao_d": fist(0.000, 0.262, 0.590, (-0.4, 1, 0), (-0.4, 0, -1))}
    return [(0, GUARD, ""), (10, wind, "suave"), (12, wind, "linear"), (15, hit, "entra"), (19, go, "sai"), (24, go, "linear"), (40, GUARD, "suave")]


def swing(_body):
    """Soco aberto que passa reto e leva o corpo junto. Passaria pela cabeça no quadro 18."""
    wind = {**GUARD, "quadril": (0.020, -0.040, -0.040), "bacia": (-28, 0, 0), "tronco": (-46, 0, 8), "cabeca": (-4, 4, 0), "mao_d": fist(0.225, -0.050, 0.560, (0.4, 0.8, 0.3))}
    hit = {**GUARD, "quadril": (0, 0.060, -0.058), "bacia": (18, 8, 0), "tronco": (34, 16, -8), "cabeca": (6, 12, -4), "pe_e": (-0.080, 0.120, 0, 8), "pe_d": (0.090, -0.060, 0.030, -28, 30),
           "mao_d": fist(0.080, 0.250, 0.640, (-0.7, 1, 0), (-1, -0.6, 0))}
    lost = {**hit, "quadril": (-0.040, 0.070, -0.070), "bacia": (40, 14, -6), "tronco": (60, 26, -16), "cabeca": (40, 20, -12), "mao_d": fist(-0.090, 0.200, 0.520, (-1, 0.2, 0), (0, -1, 0)),
            "mao_e": other(-0.215, -0.040, 0.420, (-0.2, 0.8, 0))}
    return [(0, GUARD, ""), (13, wind, "suave"), (15, wind, "linear"), (19, hit, "entra"), (25, lost, "sai"), (36, lost, "linear"), (56, GUARD, "suave")]


def duck(_body):
    """Passa por baixo do soco do quadro 18 e já volta armado."""
    low = {**GUARD, "quadril": (0.030, -0.010, -0.105), "bacia": (-6, 20, 4), "tronco": (-10, 34, 8), "cabeca": (0, 22, 6), "pe_d": (0.105, -0.095, 0.020, -24, 24)}
    return [(0, GUARD, ""), (8, GUARD, "linear"), (16, low, "sai"), (25, low, "linear"), (40, {**GUARD, "tronco": (-20, 6, 0)}, "suave"), (56, GUARD, "suave")]


def uppercut(_body):
    """De baixo para cima, com as pernas. Contato no quadro 18."""
    load = {**GUARD, "quadril": (0.020, -0.010, -0.098), "bacia": (-24, 12, 4), "tronco": (-34, 24, 10), "cabeca": (0, 4, 0), "mao_d": fist(0.170, 0.050, 0.350, (0, 1, 0.2), (-0.4, 0, 1))}
    hit = {**GUARD, "quadril": (-0.004, 0.066, -0.010), "bacia": (16, -4, 0), "tronco": (26, -8, -6), "cabeca": (0, -12, 0), "pe_e": (-0.080, 0.110, 0, 8), "pe_d": (0.090, -0.050, 0.040, -26, 40),
           "mao_d": fist(0.050, 0.245, 0.650, (-0.1, 0.5, 1), (0, -1, 0.4))}
    top = {**hit, "quadril": (-0.004, 0.066, 0.000), "tronco": (32, -14, -8), "mao_d": fist(0.030, 0.200, 0.735, (-0.1, 0.2, 1), (0, -1, 0.2)), "cabeca": (0, -18, 0)}
    return [(0, GUARD, ""), (12, load, "suave"), (14, load, "linear"), (18, hit, "entra"), (23, top, "sai"), (30, top, "linear"), (52, GUARD, "suave")]


def hit_head(_body):
    """Leva o direto do quadro 15: a cabeça vira primeiro, o corpo vem depois."""
    snap = {**GUARD, "quadril": (0.012, -0.030, -0.040), "cabeca": (40, -12, 16), "tronco": (4, -4, 4), "mao_d": fist(0.170, 0.120, 0.470, (0, 1, 0.4)), "mao_e": other(-0.170, 0.140, 0.450, (0, 1, 0.4))}
    late = {**snap, "quadril": (0.028, -0.062, -0.056), "bacia": (18, -6, 6), "tronco": (32, -10, 12), "cabeca": (52, 4, 20), "pe_d": (0.115, -0.135, 0, -30)}
    daze = {**GUARD, "quadril": (0.010, -0.040, -0.050), "tronco": (6, 16, 6), "cabeca": (14, 20, 8), "pe_d": (0.115, -0.135, 0, -30)}
    return [(0, GUARD, ""), (14, GUARD, "linear"), (17, snap, "sai"), (23, late, "sai"), (32, daze, "suave"), (42, {**daze, "cabeca": (-12, 14, -8)}, "suave"), (56, GUARD, "suave")]


# Deitado de costas; os pés apontam para quem bateu.
DOWN = {**GUARD, "mundo": 1.0, "quadril": (0, -0.120, -0.218), "bacia": (0, -86, 0), "tronco": (0, 2, 0), "cabeca": (14, -70, 6),
        "mao_d": ((0.265, -0.230, 0.060), (0.7, -0.6, -0.1), (0, 0, 1), 0.25), "mao_e": ((-0.235, -0.130, 0.055), (-0.7, 0.3, -0.1), (0, 0, 1), 0.25),
        "pe_d": (0.105, 0.080, 0.000, -26, -58), "pe_e": (-0.080, 0.020, -0.018, 14, -8), "cotovelo_d": (1, 0, -0.4), "cotovelo_e": (1, 0, -0.4)}


def knockdown(_body):
    """Leva o gancho do quadro 18, sai do chão e cai de costas no 42."""
    snap = {**GUARD, "quadril": (0, -0.020, 0.000), "bacia": (0, -10, 0), "tronco": (0, -20, 0), "cabeca": (0, -46, 0), "mao_d": hang(1, 0.06, 0.380, 0.200, 0.2), "mao_e": hang(-1, 0.06, 0.380, 0.200, 0.2)}
    fly = {**DOWN, "quadril": (0, -0.080, -0.030), "bacia": (0, -48, 0), "tronco": (0, -8, 0), "cabeca": (0, -50, 0), "mao_d": ((0.225, 0.060, 0.480), (0.4, 1, 0.3), (0, 0, -1), 0.2), "mao_e": ((-0.225, 0.060, 0.480), (-0.4, 1, 0.3), (0, 0, -1), 0.2),
           "pe_d": (0.090, 0.110, 0.095, -14, -40), "pe_e": (-0.090, 0.090, 0.070, 14, -34)}
    slap = {**DOWN, "quadril": (0, -0.120, -0.226), "pe_d": (0.100, 0.085, 0.075, -18, -70), "pe_e": (-0.090, 0.070, 0.060, 16, -60), "cabeca": (0, -84, 0)}
    jump = {**DOWN, "quadril": (0, -0.120, -0.206), "pe_d": (0.100, 0.085, 0.020, -20, -64), "pe_e": (-0.090, 0.050, 0.010, 16, -40), "cabeca": (0, -62, 0)}
    return [(0, GUARD, ""), (17, GUARD, "linear"), (21, snap, "sai"), (32, fly, "suave"), (42, slap, "entra"), (49, jump, "sai"), (56, slap, "entra"), (72, DOWN, "suave")]


def lying(_body):
    air = {**DOWN, "tronco": (0, -2, 0), "cabeca": (10, -68, 5)}
    roll = {**DOWN, "cabeca": (-22, -72, -8), "mao_e": ((-0.120, -0.060, 0.150), (0.4, -0.5, 0.2), (0, 0, -1), 0.4)}
    return [(0, DOWN, ""), (45, air, "suave"), (90, DOWN, "suave"), (130, roll, "suave"), (170, roll, "linear"), (220, DOWN, "suave")]


def get_up(_body):
    """Senta, segura o queixo, apoia a mão no chão e levanta por um joelho."""
    seat = {**DOWN, "quadril": (0, -0.110, -0.215), "bacia": (0, -14, 0), "tronco": (0, 22, 0), "cabeca": (0, 20, 0), "mao_d": ((0.200, -0.210, 0.075), (0.3, -0.7, -0.6), (0, -0.3, -1), 0.1),
            "mao_e": ((-0.195, -0.190, 0.075), (-0.3, -0.7, -0.6), (0, -0.3, -1), 0.1), "pe_d": (0.090, 0.075, 0, -14, -12), "pe_e": (-0.090, 0.055, 0, 14, -6)}
    jaw = {**seat, "mao_e": ((-0.050, 0.030, 0.400), (0.6, 0.4, 0.7), (0.5, -1, 0), 0.5), "tronco": (6, 26, 0), "cabeca": (12, 14, 8)}
    ache = {**jaw, "cabeca": (-12, 16, -8)}
    crouch = {**DOWN, "quadril": (0, -0.040, -0.150), "bacia": (0, 22, 0), "tronco": (-8, 34, 0), "cabeca": (0, 24, 0), "mao_d": ((0.165, 0.110, 0.080), (0.1, 0.7, -0.7), (0, -0.4, -1), 0.1),
              "mao_e": ((-0.105, 0.110, 0.230), (0.2, 1, -0.5), (0, -0.5, -1), 0.4), "pe_d": (0.095, -0.120, 0.035, -10, 40), "pe_e": (-0.085, 0.060, 0, 10)}
    rise = {**REST, "quadril": (0, -0.020, -0.050), "bacia": (0, 10, 0), "tronco": (0, 24, 0), "cabeca": (0, 16, 0), "mao_e": other(-0.105, 0.130, 0.340, (0.2, 1, -0.5), (0, -0.5, -1), 0.4), "pe_d": (0.085, -0.050, 0, -12), "pe_e": (-0.080, 0.050, 0, 10)}
    return [(0, DOWN, ""), (28, seat, "suave"), (46, jaw, "suave"), (58, ache, "suave"), (70, jaw, "suave"), (80, ache, "suave"), (104, crouch, "suave"), (128, rise, "suave"), (150, REST, "suave")]


def sore_hand(_body):
    """Quem bateu balança a mão doída e sopra."""
    up = {**REST, "tronco": (4, 9, 0), "cabeca": (-8, 12, 0), "mao_d": fist(0.115, 0.185, 0.500, (0.3, 0.7, 0.4), (-0.6, 0.4, -0.6), 0.2)}
    down = {**up, "mao_d": fist(0.130, 0.200, 0.450, (0.3, 0.8, -0.8), (-0.6, 0.4, -0.6), 0.1), "quadril": (0, 0, -0.022)}
    blow = {**up, "mao_d": fist(0.050, 0.180, 0.590, (-0.6, 0.6, 0.6), (-0.6, -1, 0), 0.6), "cabeca": (0, 9, 0)}
    return [(0, GUARD, ""), (12, up, "suave"), (18, down, "suave"), (24, up, "suave"), (30, down, "suave"), (36, up, "suave"), (42, down, "suave"), (56, blow, "suave"), (84, blow, "linear"), (106, REST, "suave")]


def hold_apart(_body):
    """No meio dos dois: palma em cada peito, a cabeça de um lado para o outro."""
    base = {**REST, "quadril": (0, 0, -0.034), "tronco": (0, 6, 0), "pe_d": (0.120, -0.010, 0, -26), "pe_e": (-0.120, 0.010, 0, 26), "cotovelo_d": (0.3, -0.4, -1), "cotovelo_e": (0.3, -0.4, -1)}
    a = {**base, "mao_d": fist(0.265, 0.090, 0.470, (0.4, 0.3, 1), (1, 0.2, 0), 0.05), "mao_e": other(-0.215, 0.110, 0.440, (-0.4, 0.3, 1), (-1, 0.2, 0), 0.05), "cabeca": (-48, 3, 0), "quadril": (0.022, 0, -0.036), "tronco": (-8, 6, 4)}
    b = {**base, "mao_d": fist(0.215, 0.110, 0.440, (0.4, 0.3, 1), (1, 0.2, 0), 0.05), "mao_e": other(-0.265, 0.090, 0.470, (-0.4, 0.3, 1), (-1, 0.2, 0), 0.05), "cabeca": (48, 3, 0), "quadril": (-0.022, 0, -0.036), "tronco": (8, 6, -4)}
    return [(0, a, ""), (22, a, "linear"), (42, b, "suave"), (64, b, "linear"), (84, a, "suave")]


def salute(_body):
    """Dois dedos na testa, sem parar para conversa."""
    up = {**REST, "mao_d": fist(0.085, 0.140, 0.725, (-0.6, 0.3, 0.7), (-0.6, -0.6, -0.4), 0.45), "cabeca": (0, -3, 4), "tronco": (4, 2, 0)}
    flick = {**up, "mao_d": fist(0.150, 0.215, 0.715, (-0.1, 0.8, 0.7), (-0.6, -0.6, -0.4), 0.45), "cabeca": (0, 5, 2)}
    return [(0, REST, ""), (14, up, "suave"), (24, up, "linear"), (30, flick, "entra"), (38, flick, "linear"), (54, REST, "suave")]


# --- Faxina, dança e pia ----------------------------------------------------------------------
def mop(_body):
    """A mão de cima quase parada; a de baixo empurra o pano de um lado para o outro."""
    keys = []
    for i in range(9):
        a = math.tau * i / 8
        s, c = math.sin(a), math.cos(a)
        keys.append((i * 10, {**REST, "mundo": 1.0, "quadril": (0.020 * s, 0.012 + 0.010 * c, -0.036), "bacia": (-8 * s, 6, 2 * s), "tronco": (-12 * s, 20 + 3 * c, 3 * s), "cabeca": (-9 * s, 26, 0),
                              "mao_e": other(-0.020 + 0.012 * s, 0.165, 0.500, (0.6, 0.8, 0.2), (0.6, -0.8, 0), 0.95),
                              "mao_d": fist(0.030 + 0.052 * s, 0.225 + 0.016 * c, 0.365, (-0.6, 0.8, 0), (-0.8, -0.6, 0), 0.95), "pe_d": (0.095, -0.050, 0, -18), "pe_e": (-0.085, 0.060, 0, 12)}, "linear"))
    return keys


BEAT = 57 / 2


def dance(_body):
    """Quatro batidas: passo e junta, estalando os dedos na altura da cintura."""
    def on(side):
        s = side
        return {**REST, "quadril": (0.034 * s, 0, -0.022), "bacia": (-8 * s, 2, 6 * s), "tronco": (14 * s, 5, -7 * s), "cabeca": (6 * s, 4, 7 * s),
                "mao_d": fist(0.165, 0.130 + 0.03 * s, 0.420 + 0.045 * s, (0.1, 1, 0.3), (-0.6, 0, 0.8), 0.55), "mao_e": other(-0.165, 0.130 - 0.03 * s, 0.420 - 0.045 * s, (-0.1, 1, 0.3), (0.6, 0, 0.8), 0.55),
                "pe_d": (0.100 if s > 0 else 0.060, 0.01, 0 if s > 0 else 0.0, -18, 0 if s > 0 else 24), "pe_e": (-0.100 if s < 0 else -0.060, 0.01, 0 if s < 0 else 0.0, 18, 0 if s < 0 else 24)}

    def dip(side):
        p = on(side)
        return {**p, "quadril": (0, 0, -0.056), "bacia": (0, 5, 0), "tronco": (0, 10, 0), "cabeca": (0, 11, 0), "mao_d": fist(0.170, 0.140, 0.385, (0.1, 1, 0.1), (-0.6, 0, 0.8), 0.9), "mao_e": other(-0.170, 0.140, 0.385, (-0.1, 1, 0.1), (0.6, 0, 0.8), 0.9),
                "pe_d": (0.085, 0.01, 0.0, -16, 6), "pe_e": (-0.085, 0.01, 0.0, 16, 6)}
    keys, order = [(0, dip(1), "")], (1, -1, 1, -1)
    for i, s in enumerate(order):
        keys += [(round(BEAT * (i + 0.45)), on(s), "sai"), (round(BEAT * (i + 1)), dip(s), "entra")]
    return keys


def twist(_body):
    """O twist: os dois pés giram na ponta, o quadril vai para um lado e os braços para o outro."""
    keys = []
    for i in range(9):
        s = 1 if i % 2 else -1
        deep = 0.022 * math.sin(math.tau * i / 8)
        keys.append((round(BEAT * i / 2), {**REST, "quadril": (0.012 * s, 0, -0.052 - deep), "bacia": (26 * s, 5, 0), "tronco": (-44 * s, 9, 0), "cabeca": (4 * s, 3, 5 * s),
                                           "mao_d": fist(0.150, 0.150, 0.415, (-0.1, 1, 0.1), (-1, 0, 0), 0.9), "mao_e": other(-0.150, 0.150, 0.415, (0.1, 1, 0.1), (1, 0, 0), 0.9),
                                           "pe_d": (0.072, 0.0, 0.004, -8 + 26 * s, 14), "pe_e": (-0.072, 0.0, 0.004, 8 + 26 * s, 14)}, "suave"))
    return keys


def wash(_body):
    """Lava o rosto na pia, a 0,33 de altura."""
    low = {**REST, "mundo": 1.0, "quadril": (0, -0.040, -0.040), "bacia": (0, 14, 0), "tronco": (0, 28, 0), "cabeca": (0, 34, 0), "mao_d": ((0.045, 0.215, 0.370), (-0.4, 1, 0), (-0.3, 0, 1), 0.35), "mao_e": ((-0.045, 0.215, 0.370), (0.4, 1, 0), (0.3, 0, 1), 0.35)}
    face = {**low, "mao_d": ((0.045, 0.195, 0.555), (-0.3, 0.2, 1), (0, -1, 0.1), 0.25), "mao_e": ((-0.045, 0.195, 0.555), (0.3, 0.2, 1), (0, -1, 0.1), 0.25), "cabeca": (0, 30, 0)}
    rub = {**face, "mao_d": ((0.045, 0.190, 0.590), (-0.3, 0.2, 1), (0, -1, 0.1), 0.25), "mao_e": ((-0.045, 0.190, 0.590), (0.3, 0.2, 1), (0, -1, 0.1), 0.25)}
    return [(0, low, ""), (14, {**low, "mao_d": ((0.060, 0.215, 0.360), (-0.4, 1, 0), (-0.3, 0, 1), 0.35)}, "suave"), (28, low, "suave"), (42, face, "suave"), (50, rub, "suave"), (58, face, "suave"), (66, rub, "suave"), (90, low, "suave")]


def made(sit):
    result = {"walk": walk, "walk_mop": walk_mop, "stagger": stagger, "punch_r": told(punch), "punch_l": flipped(punch), "hit_r": told(hit_head), "hit_l": flipped(hit_head)}
    for make in (stand, sway, vomit, wipe, argue_point, argue_yell, shove, shoved, swing, duck, uppercut, knockdown, lying, get_up, sore_hand, hold_apart, salute, mop, dance, twist, wash):
        result[make.__name__] = told(make)
    result.update(of_sit(sit))
    return result
