"""Andares das ameaças: a passada sai da velocidade em que o jogo move o corpo.

Cada andar diz a velocidade (metros por segundo na escala 1), os ciclos por segundo e a fração
do ciclo que o pé fica no chão. O tamanho do passo é consequência, e o pé de apoio volta na
mesma velocidade em que o corpo vai: não desliza.
"""

import math

from mathutils import Vector

FPS = 60.0
## Quanto da perna esticada o passo pode usar.
REACH = 0.985

WALK = dict(
    duty=(0.62, 0.62), ahead=0.0, lift=0.16, kick=0.0, bob=0.03, low=0.05, sway=0.06, twist=6,
    chest=8, roll=3, bend=0, nod=3, loll=0, swing=(0.3, 0.3), lag=0.04, cross=0.04, up=0.05,
    back=0.0, toe=32, strike=10, limp=0.0, apart=0.5, base={}, plant={})
RUN = dict(
    WALK, duty=(0.36, 0.36), ahead=0.12, lift=0.28, kick=0.22, bob=0.06, low=0.18, sway=0.03,
    twist=10, chest=16, roll=4, bend=3, nod=4, swing=(0.55, 0.55), lag=0.06, cross=0.08, up=0.18,
    toe=48, strike=6)

wave = lambda phase: math.cos(math.tau * phase)  # noqa: E731


def step(phase, duty, travel):
    """Onde está o pé no ciclo: frente (na medida de `travel`), altura de 0 a 1 e parte do voo."""
    phase %= 1.0
    if phase < duty:
        return travel * (0.5 - phase / duty), 0.0, None
    t = (phase - duty) / (1 - duty)
    # Sai e chega já andando para trás, como o chão: sem isso o pé patina na troca.
    pull = -travel * (1 - duty) / duty * 0.7
    a, b = -travel * 0.5, travel * 0.5
    t2, t3 = t * t, t * t * t
    place = (
        a * (2 * t3 - 3 * t2 + 1) + pull * (t3 - 2 * t2 + t) + b * (3 * t2 - 2 * t3)
        + pull * (t3 - t2))
    return place, math.sin(math.pi * t), t


def pitch(phase, duty, t, g):
    """Inclinação do pé: calcanhar sobe no fim do apoio e a ponta sobe antes de pisar."""
    if t is None:
        u = (phase % 1.0) / duty
        if u < 0.12:
            return -g["strike"] * (1 - u / 0.12)
        return g["toe"] * max((u - 0.55) / 0.45, 0.0) ** 1.6
    if t < 0.7:
        return g["toe"] * math.cos(t / 0.7 * math.pi / 2)
    return -g["strike"] * (t - 0.7) / 0.3


def smooth(values, limits, spread):
    """Curva fechada e macia que nunca passa do limite de cada quadro."""
    count = len(values)
    low = [min(v, m) for v, m in zip(values, limits)]
    kernel = [math.exp(-0.5 * (k / spread) ** 2) for k in range(-3 * spread, 3 * spread + 1)]
    total = sum(kernel)
    soft = [
        sum(low[(i + k - 3 * spread) % count] * w for k, w in enumerate(kernel)) / total
        for i in range(count)]
    over = max(max(s - m for s, m in zip(soft, limits)), 0.0)
    return [s - over for s in soft]


def biped(maker, gait):
    """Um ciclo de andar ou correr. Devolve as poses e a velocidade exata."""
    kind = RUN if gait.get("run") else WALK
    g = {**kind, **gait}
    base = {**maker.base, **g["base"]}
    frames = max(round(FPS / g["cadence"]), 6)
    span = frames / FPS
    leg, toes = maker.leg, maker.toes / maker.leg
    feet, limits, wanted = [], [], []
    front = base["hip"][1]
    for i in range(frames):
        phase = i / frames
        row, limit = {}, 9.0
        for side, low, shift in ((0, "l", 0.0), (1, "r", g["apart"])):
            duty = g["duty"][side]
            travel = g["speed"] * duty * span / leg
            place, air, t = step(phase + shift, duty, travel)
            tilt = pitch(phase + shift, duty, t, g)
            rise = max(math.sin(math.radians(tilt)), 0.0) * toes
            place += g["ahead"] + (toes * (1 - math.cos(math.radians(tilt))) if tilt > 0 else 0.0)
            weak = 1.0 - g["limp"] * side
            height = air * g["lift"] * weak
            if t is not None:
                height += g["kick"] * weak * math.sin(math.pi * min(t * 1.5, 1.0))
            row[low] = (base["foot_" + low][0], place, height), tilt
            room = REACH ** 2 - min((place - front) ** 2, 0.9)
            limit = min(limit, math.sqrt(room) - 1.0 + height + rise)
        feet.append(row)
        limits.append(limit)
        drop = g["bob"] * wave(2 * (phase - g["low"]))
        dip = g["limp"] * 0.07 * max(-wave(phase - g["duty"][0] / 2), 0.0)
        wanted.append(base["hip"][2] - drop - dip)
    hips = smooth(wanted, limits, max(frames // 16, 1))
    poses = []
    for i in range(frames + 1):
        phase = (i % frames) / frames
        # Joelho para a frente e para baixo: de perna para trás, a coxa não abre para o lado.
        p = dict(base, knee=(0.04, -0.6))
        lean = wave(phase - g["duty"][0] / 2)
        turn = wave(phase)
        p["hip"] = (base["hip"][0] - g["sway"] * lean, front, hips[i % frames])
        p["hips"] = (
            base["hips"][0] - g["twist"] * turn, base["hips"][1], base["hips"][2] + g["roll"] * lean)
        heavy = g["limp"] * 9 * max(-lean, 0.0)
        p["spine"] = (
            base["spine"][0] + g["chest"] * wave(phase - g["lag"]),
            base["spine"][1] + g["bend"] * wave(2 * (phase - g["low"])) + heavy,
            base["spine"][2] - g["roll"] * 1.3 * lean + heavy * 0.6)
        p["head"] = (
            base["head"][0] - (g["chest"] - g["twist"]) * wave(phase - g["lag"]) * 0.6,
            base["head"][1] + g["nod"] * wave(2 * (phase - g["low"] - 0.1)),
            base["head"][2] + g["loll"] * wave(phase - 0.3))
        for low, sign in (("l", -1), ("r", 1)):
            p["foot_" + low], p["toe_" + low] = feet[i % frames][low]
            go = sign * wave(phase - g["lag"])
            ahead, behind = max(go, 0.0), max(-go, 0.0)
            d, f, c = base["arm_" + low]
            swing = g["swing"][0 if low == "l" else 1]
            p["arm_" + low] = (
                d - g["cross"] * ahead, f + swing * go, c + g["up"] * ahead + g["back"] * behind)
        for low, hand in g["plant"].items():
            p.update(plant(maker, low, hand, phase, g["speed"], span))
        poses.append(p)
    done = [maker.apply(p) for p in poses]
    print("ANDAR %-8s quadros %d passo %.2f quadril %.2f a %.2f" % (
        gait["name"], frames, g["speed"] * g["duty"][0] * span / leg, min(hips), max(hips)))
    return done, g["speed"]


def plant(maker, low, hand, phase, speed, span):
    """Mão que pisa como um pé, no lugar dela embaixo do ombro."""
    side = low.upper()
    travel = speed * hand["duty"] * span
    place, air, _ = step(phase + hand["phase"], hand["duty"], travel)
    shoulder = maker.body.rest[side + "_Upperarm"].translation
    out = shoulder.x * (1 + hand.get("out", 0.2))
    spot = Vector((
        out, shoulder.y - hand["ahead"] * maker.arm - place,
        maker.claw * hand.get("palm", 0.4) + air * hand.get("lift", 0.2) * maker.arm))
    tip = hand.get("fingers", (0, 0.35, -1))
    curl = hand.get("grip", 0.9) + 0.3 * air
    return {"hand_" + low: (spot, tip, hand.get("face", (0, -1, -0.35)), min(curl, 1.0))}


def crawler(maker, gait):
    """Patas que pisam em ordem. `side` anda para a direita, como caranguejo."""
    g = {**dict(duty=0.6, lift=0.16, bob=0.02, sway=0.02, pitch=0.0, roll=0.0, press=-0.02,
                stagger=0.08, head=3, rock=0.0), **gait}
    frames = max(round(FPS / g["cadence"]), 6)
    span = frames / FPS
    travel = g["speed"] * g["duty"] * span / maker.size
    phases = pairs(maker) if g.get("gallop") else order(maker, g["stagger"])
    poses = []
    for i in range(frames + 1):
        phase = (i % frames) / frames
        steps = []
        for shift in phases:
            place, air, _ = step(phase + shift, g["duty"], travel)
            way = (place, 0) if g.get("side") else (0, place)
            steps.append((*way, air * g["lift"]))
        beat, half = wave(phase), wave(2 * phase)
        poses.append(maker.apply(
            dict(maker.REST, move=(g["sway"] * beat, g["rock"] * wave(phase - 0.25),
                                   g["press"] + g["bob"] * (beat if g["rock"] else half)),
                 rot=(g["head"] * 0.6 * beat, g["pitch"] * wave(phase - 0.1), g["roll"] * beat),
                 head=(-g["head"] * beat, 0, 0)), steps))
    print("ANDAR %-8s quadros %d passada %.2f m" % (gait["name"], frames, travel * maker.size))
    return poses, g["speed"]


def order(maker, stagger):
    """Vizinhas alternadas em cada lado, e os dois lados trocados."""
    spots = [maker.body.rest[c[-1]].translation for c in maker.legs]
    middle = sum(s.x for s in spots) / len(spots)
    phases = [0.0] * len(spots)
    for side in (0, 1):
        row = [i for i, s in enumerate(spots) if (s.x > middle) == bool(side)]
        row.sort(key=lambda i: spots[i].y)
        for place, i in enumerate(row):
            phases[i] = (side + place) * 0.5 - stagger * place
    return phases


def pairs(maker):
    """Galope: as duas de trás empurram quase juntas, e depois as duas da frente recebem."""
    spots = [maker.body.rest[c[-1]].translation for c in maker.legs]
    middle = sum(s.y for s in spots) / len(spots)
    return [(0.0 if s.y > middle else 0.5) + (0.1 if s.x > 0 else 0.0) for s in spots]
