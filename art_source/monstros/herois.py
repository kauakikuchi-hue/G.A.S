"""Os movimentos de cada herói. Um não repete o gesto do outro.

- Shark: lutador de telecatch. Largo, solto, tudo faz onda do quadril para as pontas.
- Quickstep: não sabe ficar parado. Quica na ponta do pé, golpeia com o quadril e freia de lado.
- Meteoro: pesado e vaidoso. Começa devagar, para firme e gosta de ser olhado.
"""

import math

from heroi import REST, flip, pose

FIST, OPEN, CLAW = (1.0, 0.0, 0.0), (0.05, 0.0, 0.0), (0.42, 0.0, 0.0)
POINT, THUMB = (1.0, 1.0, 0.0), (1.0, 0.0, 1.0)
UP_PALM, FRONT_PALM = (0.1, 0.35, 1.0), (0.0, 1.0, 0.1)
AKIMBO = dict(pole=(1, -0.55, 0.1), palm=(-0.6, -0.7, -0.4), grip=FIST)


def arm(low, spot, **more):
    """Um braço inteiro: `spot`, e o que mudar em pole, palm, grip, bend e sh."""
    return {"arm_" + low: spot, **{k + "_" + low: v for k, v in more.items()}}


def both(spot, **more):
    return {**arm("l", spot, **more), **arm("r", spot, **more)}


def folded(over, under, hug, up=0):
    """Braços cruzados: a mão direita engancha no bíceps esquerdo e a esquerda some sob o direito.

    `hug`: quanto o ombro vem para a frente. Sem isso, a mão não chega ao outro braço.
    """
    return dict(tie=1, **shoulders(up, hug),
                **arm("r", over, pole=(1, 0.2, -0.8), palm=(-0.1, -1, -0.4), grip=(0.45, 0, 0), bend=36),
                **arm("l", under, pole=(1, 0.2, -0.8), palm=(0, -1, 0.2), grip=(0.2, 0, 0), bend=16))


def shoulders(up, front):
    return dict(sh_l=(up, front), sh_r=(up, front))


def tail(angle, fold=0.0):
    """Perna no ar, `angle` graus para trás e quase esticada: `fold` é quanto o joelho dobra."""
    long = 0.985 - fold
    way = math.radians(angle)
    return (-0.03, -math.sin(way) * long, 1.0 - math.cos(way) * long)


# ------------------------------------------------------------------ Shark

SHARK = pose(
    REST, hip=(0.05, 0, -0.1), hips=(10, 0, -5), spine=(-8, 8, 4), chest=(-6, -10, 6),
    head=(6, 2, -5), arm_l=(0.44, 0.2, -0.76), arm_r=(0.5, 0.02, -0.74), pole_l=(1, -0.9, 0.1),
    pole_r=(1, -0.9, 0.1), foot_l=(0.14, 0.24, 0), foot_r=(0.12, -0.16, 0), turn_l=24, turn_r=-34,
    grip_l=CLAW, grip_r=CLAW)
WIDE = pose(SHARK, foot_l=(0.26, 0.06, 0), foot_r=(0.26, -0.06, 0), turn_l=32, turn_r=-32,
            hip=(0, 0, -0.2), hips=(0, 0, 0), spine=(0, 6, 0), chest=(0, -6, 0), head=(0, 0, 0))


def shark():
    s, w = SHARK, WIDE
    other = dict(hip=(-0.15, 0.02, -0.13), hips=(-8, 0, 8), spine=(4, 9, -5), chest=(5, -10, -6))
    idle = [
        (0, s),
        (42, pose(s, head=(30, 5, -9), spine=(4, 9, 5), hip=(0.12, 0, -0.14), hips=(12, 0, -8))),
        (70, pose(s, head=(26, 2, -6), spine=(2, 6, 6), hip=(0.13, 0, -0.13), hips=(12, 0, -8))),
        (98, pose(s, head=(-4, 6, 4), **other)),
        # Estala o pescoço para um lado e para o outro.
        (112, pose(s, head=(-8, -4, 24), sh_l=(16, 0), sh_r=(4, 0), grip_l=FIST, grip_r=FIST,
                   **other)),
        (126, pose(s, head=(-2, 2, -20), sh_l=(2, 0), sh_r=(16, 0), grip_l=FIST, grip_r=FIST,
                   **other)),
        (146, pose(s, head=(-30, 4, 8), **other, **arm("l", (0.42, 0.16, -0.42), **AKIMBO))),
        (178, pose(s, head=(-24, 6, 6), **other, **arm("l", (0.42, 0.14, -0.44), **AKIMBO))),
    ]
    crouch = pose(w, hip=(0, -0.04, -0.36), spine=(0, 34, 0), chest=(0, 12, 0), head=(0, -30, 0),
                  **both((0.02, 0.5, -0.62), pole=(1, 0, 0.3), sh=(14, 16), grip=FIST))
    roar = pose(w, hip=(0, 0.03, -0.07), spine=(0, -16, 0), chest=(0, -16, 0), head=(0, -24, 0),
                **both((0.66, 0.1, 0.68), pole=(1, -0.4, -0.3), palm=(-0.4, 1, 0), grip=CLAW))
    pump = pose(w, hip=(0.08, 0, -0.2), hips=(-14, 0, -4), spine=(-10, 2, 6), head=(-10, -10, 6),
                **arm("l", (0.42, 0.16, -0.42), **AKIMBO),
                **arm("r", (0.36, 0.34, 0.12), pole=(1, -0.3, -0.8), grip=FIST))
    punch = pose(pump, hip=(0.03, 0.04, -0.08), hips=(12, 0, 3), spine=(12, -8, -6), sh_r=(14, 4),
                 head=(14, -20, -6), arm_r=(0.16, 0.12, 0.98))
    cheer = [
        (0, crouch), (12, pose(crouch, hip=(0, -0.05, -0.42), spine=(0, 40, 0))), (19, roar),
        (40, pose(roar, hip=(0.05, 0.02, -0.1), chest=(6, -20, 5), head=(10, -28, 8))),
        (62, pose(roar, hip=(-0.05, 0.02, -0.1), chest=(-6, -20, -5), head=(-10, -28, -8))),
        (78, pump), (86, punch), (96, pose(pump, hip=(0.09, 0, -0.24))), (104, punch),
        (126, pose(punch, hips=(14, 0, 4), hip=(0.05, 0.04, -0.09))),
    ]
    # Pouso: cai de quatro, feito bicho; a cabeça levanta por último e procura a presa.
    slap = pose(w, hip=(0, -0.12, -0.76), spine=(0, 64, 0), chest=(0, 18, 0), head=(0, -44, 0),
                foot_l=(0.3, 0.12, 0), foot_r=(0.28, -0.2, 0), toe_r=30, plant_l=1, plant_r=1,
                **both((0.36, 0.52, -0.8), pole=(1, -0.5, 0.4), palm=(0, 0, -1), grip=OPEN))
    land = [
        (0, pose(slap, hip=(0, 0, -0.18), spine=(0, 14, 0), chest=(0, -4, 0), head=(0, -4, 0),
                 plant_l=0, plant_r=0,
                 **both((0.8, 0.1, 0.42), pole=(1, -0.4, -0.2), palm=(0, 0, -1), grip=OPEN))),
        (4, slap), (13, pose(slap, hip=(0, -0.06, -0.7), head=(0, -58, 0))),
        (25, pose(slap, hip=(0.03, -0.1, -0.72), head=(20, -64, 8))),
        (36, pose(w, hip=(0, 0.02, -0.24), spine=(0, 24, 0), head=(0, -6, 0),
                  **both((0.5, -0.1, -0.76), sh=(10, -10), grip=CLAW))),
        (46, s),
    ]
    waist = pose(s, **both((0.42, 0.16, -0.42), **AKIMBO))
    shrug = pose(w, hip=(0, 0, -0.14), spine=(0, -4, 0), chest=(0, -6, 0), head=(6, 4, 16),
                 **both((0.6, 0.42, -0.2), pole=(0.6, -0.6, -1), palm=UP_PALM, grip=OPEN,
                        sh=(26, 0), bend=-24))
    sigh = pose(s, hip=(0.03, 0.02, -0.18), spine=(0, 24, 3), chest=(0, 10, 0), head=(4, 28, -6),
                **both((0.24, 0.24, -0.9), sh=(-8, 10), grip=OPEN))
    cock = pose(s, hips=(14, 0, -5), spine=(16, 4, 4), head=(-20, -4, -8),
                **arm("l", (0.42, 0.16, -0.42), **AKIMBO),
                **arm("r", (-0.2, 0.5, 0.12), pole=(1, 0.2, -0.2), palm=(-0.3, -1, 0), grip=OPEN,
                      bend=40))
    shoo = pose(cock, hips=(-10, 0, -6), spine=(-16, -4, 6), head=(26, -8, 8),
                **arm("r", (0.74, 0.5, 0.22), pole=(0.8, -0.6, -0.6), palm=(0, 0.3, -1), grip=OPEN,
                      bend=-36))
    scorn = [
        (0, pose(w, hip=(0, 0.02, -0.24), spine=(0, 22, 0), head=(0, -14, 0))),
        (12, pose(w, head=(46, 2, -6), spine=(14, 8, 0), hip=(-0.04, 0, -0.2))),
        (30, pose(w, head=(44, -2, -8), spine=(16, 6, 0), hip=(-0.05, 0, -0.18))),
        (44, pose(w, head=(-46, 2, 6), spine=(-14, 8, 0), hip=(0.05, 0, -0.2))),
        (60, pose(w, head=(-42, -2, 8), spine=(-16, 6, 0), hip=(0.05, 0, -0.18))),
        (72, shrug), (92, pose(shrug, head=(-6, 2, -14), hip=(0.03, 0, -0.16))),
        (106, sigh), (120, pose(sigh, head=(-6, 30, 4))), (131, cock), (139, shoo),
        (152, pose(shoo, head=(30, -4, 10))), (168, waist),
        (182, pose(waist, head=(-14, 10, 6), hip=(0.07, 0, -0.12))),
    ]
    # De mal: ombro caído, cabeça que não acredita, um olhar de lado para a equipe e um chute no
    # chão. O capuz tapa o rosto de quem olha de cima: a cabeça nunca abaixa muito.
    gloom = pose(s, hip=(0.04, 0, -0.17), hips=(4, 2, -4), spine=(0, 18, 3), chest=(0, 8, 0),
                 head=(6, 2, -5), **both((0.24, 0.24, -0.9), sh=(-12, 12), grip=(0.25, 0, 0)))
    sulk = [
        (0, gloom), (12, pose(gloom, head=(-28, 4, 5), chest=(-6, 8, 0))),
        (24, pose(gloom, head=(26, 4, -7), chest=(6, 8, 0))),
        (36, pose(gloom, head=(-22, 6, 5), chest=(-4, 9, 0))),
        (52, pose(gloom, head=(46, -12, -10), spine=(10, 12, 5), chest=(8, 2, 0), sh_l=(12, 4))),
        (70, pose(gloom, head=(42, -14, -8), spine=(10, 11, 5), chest=(8, 1, 0), sh_l=(14, 4))),
        (84, pose(gloom, head=(-20, 8, 6), spine=(-6, 22, 0))),
        (100, pose(gloom, hip=(0.07, -0.02, -0.12), spine=(0, 14, 5), chest=(0, 2, 0), head=(4, 8, -6),
                   foot_r=(0.1, -0.34, 0.1), toe_r=40)),
        (109, pose(gloom, hip=(0.08, 0, -0.13), hips=(12, -4, -5), foot_r=(0.06, 0.3, 0.07), toe_r=-6,
                   head=(4, 14, -4), arm_l=(0.3, 0.36, -0.8), arm_r=(0.34, -0.1, -0.86))),
        (124, pose(gloom, foot_r=(0.12, -0.16, 0))),
        (150, pose(gloom, **both((0.42, 0.16, -0.42), **AKIMBO), head=(24, 0, -8))),
        (176, pose(gloom, **both((0.42, 0.16, -0.42), **AKIMBO), head=(-24, -2, 8),
                   hip=(-0.05, 0, -0.15), hips=(-4, 2, 4))),
    ]
    crouched = pose(w, hip=(0, -0.12, -0.46), spine=(0, 40, 0), chest=(0, 8, 0), head=(0, -40, 0),
                    foot_l=(0.12, 0.08, 0), foot_r=(0.12, -0.08, 0), toe_l=18, toe_r=18,
                    **both((0.34, -0.72, -0.42), pole=(0.6, -0.4, 1), grip=OPEN))
    spread = both((0.74, -0.16, 0.42), pole=(1, -0.6, -0.3), palm=(0, 0.2, -1), grip=OPEN)
    dive = pose(REST, hip=(0, 0, 0), spine=(0, 10, 0), chest=(0, -26, 0), head=(0, -26, 0),
                foot_l=(0.1, -0.1, 0.42), foot_r=(0.12, -0.5, 0.34), toe_l=40, toe_r=66, **spread)
    dive2 = pose(dive, foot_l=(0.12, -0.42, 0.3), foot_r=(0.1, -0.14, 0.44), hips=(12, 0, 8),
                 spine=(-10, 12, -8), arm_l=(0.7, -0.3, 0.6), arm_r=(0.84, 0.06, 0.2))
    return dict(
        idle=dict(keys=idle, frames=200, loop=True, alive=1.5),
        cheer=dict(keys=cheer, frames=150, loop=True),
        land=dict(keys=land, frames=46, tight=("hip", "arm_l", "arm_r")),
        scorn=dict(keys=scorn, frames=186),
        sulk=dict(keys=sulk, frames=200, loop=True, alive=1.5),
        launch=dict(keys=[(0, s), (9, crouched), (13, crouched),
                          (18, pose(crouched, hip=(0, 0, -0.02), spine=(0, 0, 0), toe_l=50, toe_r=50,
                                    head=(0, -10, 0), **both((0.05, 0.3, 0.94), grip=OPEN)))],
                    frames=18, tight=("hip", "arm_l", "arm_r")),
        fall=dict(keys=[(0, dive), (13, dive2)], frames=26, loop=True, air=True),
        leap=dict(keys=dolphin(0), frames=44, air=True, alive=0.0),
        twist=dict(keys=dolphin(360), frames=44, air=True, alive=0.0),
        bite=dict(keys=[(0, REST)], frames=72, loop=True, air=True, alive=0.0, layer=thrash),
    )


def dolphin(whirl):
    """O salto do vídeo "Salto-Delfin 1": a força entra pela cabeça e sai pela cauda. O jogo cuida
    da curva; aqui o corpo faz a onda dentro dela. `whirl`: parafuso no ar."""
    fins = dict(pole=(1, -0.6, 0.2), palm=(-0.2, 0, -1), grip=OPEN)
    out = pose(REST, hip=(0, 0, 0), hips=(0, 0, 0), spine=(0, -16, 0), chest=(0, -10, 0),
               head=(0, -22, 0), foot_l=tail(30), foot_r=tail(36, 0.02), toe_l=74, toe_r=74,
               turn_l=0, turn_r=0, **both((0.22, -0.34, -0.88), **fins))
    kick = pose(out, hips=(0, 8, 0), spine=(0, 10, 0), chest=(0, 2, 0), foot_l=tail(-16),
                foot_r=tail(-10, 0.02))
    wings = pose(out, hips=(0, -8, 0), spine=(0, -24, 0), chest=(0, -20, 0), head=(0, -30, 0),
                 foot_l=tail(38, 0.02), foot_r=tail(48, 0.08), **both((0.92, -0.16, 0.06), **fins))
    fold = pose(out, hips=(0, 16, 0), spine=(0, 44, 0), chest=(0, 12, 0), head=(0, 6, 0),
                foot_l=tail(4), foot_r=tail(10, 0.02), **both((0.34, 0.74, 0.4), **fins))
    enter = pose(out, hips=(0, 4, 0), spine=(0, 14, 0), chest=(0, 0, 0), head=(0, 14, 0),
                 foot_l=tail(34), foot_r=tail(42, 0.03),
                 **both((-0.02, 0.24, 0.95), pole=(1, -0.3, 0), palm=FRONT_PALM, grip=OPEN))
    return [
        (0, out), (6, kick), (16, pose(wings, whirl=whirl * 0.3)),
        (26, pose(fold, whirl=whirl * 0.9)), (34, pose(enter, whirl=whirl)),
        (44, pose(enter, spine=(0, -4, 0), foot_l=tail(2), foot_r=tail(6), whirl=whirl))]


# Quanto o jogo deita o corpo na mordida (`BITE_PITCH`, em `hero_shark.gd`).
FLAT = 1.2


def swing(angle):
    """Giro de lado visto de cima, com o corpo deitado."""
    return angle * math.cos(FLAT), 0, -angle * math.sin(FLAT)


def thrash(f, p):
    """Mordida de tubarão: a boca não solta. A cabeça serra de um lado para o outro, o tronco vem
    atrás e as pernas chicoteiam para o lado contrário. A cada três serradas ele se encolhe e puxa.
    O jogo prende a boca no alvo; tudo aqui gira em volta dela."""
    force = 0.72 + 0.28 * math.cos(math.tau * f / 72)
    wave = lambda late: force * math.sin(math.tau * (f / 24 - late))  # noqa: E731
    curl = (0.5 - 0.5 * math.cos(math.tau * (f - 4) / 72)) ** 2
    head, chest, tail_ = 32 * wave(0), 13 * wave(0.14), -26 * wave(0.1)
    third = tuple(x / 3 for x in swing(3 * (chest - tail_)))
    p["hips"] = tuple(x + y for x, y in zip(swing(tail_), (0, 12 * curl, 0)))
    for part in ("spine_a", "spine_b", "spine_c"):
        p[part] = (third[0], -9 + 22 * curl, third[2])
    p["chest"] = (0, -8 + 8 * curl, 0)
    p["neck"] = tuple(x + y for x, y in zip(swing(head - chest), (0, -30 - 10 * curl, 0)))
    p["head"] = tuple(x + y for x, y in zip(swing(head - chest), (0, -30 - 14 * curl, 0)))
    for low, sign, beat_ in (("l", 1, 0.0), ("r", -1, 0.5)):
        p.update(arm(low, (0.3, 0.42 + 0.05 * wave(0.3), 0.62), pole=(1, -0.1, -0.5),
                     palm=(-0.8, 0.5, 0.2), grip=CLAW, sh=(12, 14)))
        kick = math.sin(math.tau * (f / 24 - 0.2 - beat_))
        lash = math.radians(-34 * wave(0.24))
        p["foot_" + low] = (
            0.03 + sign * math.sin(lash) * 0.9, 0.12 + 0.3 * curl - 0.26 * kick,
            0.05 + 0.3 * curl + 0.12 * max(kick, 0) + 0.2 * (1 - math.cos(lash)))
        p["toe_" + low] = (62,)
        p["turn_" + low] = (0,)


# -------------------------------------------------------------- Quickstep

QUICK = pose(
    REST, hip=(0, 0.02, -0.12), hips=(-16, 6, 0), spine=(8, 10, 0), chest=(4, 0, 0),
    head=(6, -12, 0), arm_l=(0.2, 0.46, -0.3), arm_r=(0.3, 0.18, -0.46), pole_l=(0.8, -1, -0.5),
    pole_r=(0.8, -1, -0.5), grip_l=(0.7, 0, 0), grip_r=(0.7, 0, 0), foot_l=(0.05, 0.2, 0),
    foot_r=(0.06, -0.24, 0), turn_l=4, turn_r=-38, toe_r=22, toe_l=6)
COOL = pose(
    REST, hip=(0.06, 0, -0.07), hips=(-6, 0, -7), spine=(4, -2, 6), chest=(2, -4, 6),
    head=(4, 0, -6), foot_l=(0.12, 0.12, 0), foot_r=(0.04, -0.04, 0), turn_l=28, turn_r=-20,
    arm_l=(0.3, 0.12, -0.86), arm_r=(0.34, 0.06, -0.84))


def beat(f, every):
    """De 0 a 1 e de volta, com o alto demorando mais que o baixo: quique, não gangorra."""
    return abs(math.sin(math.pi * f / every)) ** 0.8


def quickstep():
    q, c = QUICK, COOL
    waist = arm("l", (0.4, 0.14, -0.44), **AKIMBO)

    def bounce(f, p):
        """Quica na ponta dos pés; depois do minuto dele, para e bate o pé."""
        calm = min(max((f - 92) / 8, 0), 1) * min(max((170 - f) / 6, 0), 1)
        up = beat(f, 11) * (1 - calm)
        x, y, z = p["hip"]
        p["hip"] = (x, y, z + 0.075 * up - 0.02 * (1 - calm))
        for low, mark in (("l", 0), ("r", 11)):
            lift = max(math.sin(math.tau * (f + mark) / 22), 0) * (1 - calm)
            a, b_, k = p["foot_" + low]
            p["foot_" + low] = (a, b_, k + 0.05 * lift)
            p["toe_" + low] = (p["toe_" + low][0] + 20 * up * (1 - calm),)
            a, b_, k = p["arm_" + low]
            p["arm_" + low] = (a, b_, k + 0.05 * beat(f - 3, 11) * (1 - calm))
        tap = max(math.sin(math.tau * (f - 100) / 15), 0) * calm
        p["toe_l"] = (p["toe_l"][0] * (1 - calm) - 24 * tap,)
        more(p, "head", 0, 7 * tap, 0)
        more(p, "arm_l", 0, 0, 0.035 * tap)

    def buzz(f, p):
        """Pose de foto, mas ele não cabe em si: treme de vontade de sair correndo."""
        up = beat(f, 9)
        more(p, "hip", 0, 0, 0.03 * up)
        more(p, "chest", 0, -2.5 * up, 0)
        more(p, "head", 0, 3 * beat(f - 2, 9), 0)
        for low in "lr":
            more(p, "arm_" + low, 0, 0, 0.03 * beat(f - 3, 9))

    look = arm("l", (-0.12, 0.52, 0.04), pole=(1, 0.1, -0.5), palm=(-0.2, -1, 0.1), grip=FIST)
    idle = [
        (0, q), (22, q), (28, pose(q, head=(52, -8, 0), spine=(18, 8, 0))),
        (46, pose(q, head=(48, -8, 0), spine=(18, 8, 0))),
        (53, pose(q, head=(-50, -8, 0), spine=(-10, 8, 0))),
        (74, pose(q, head=(-46, -8, 0), spine=(-10, 8, 0))), (84, q),
        (100, pose(c, head=(16, 22, 8), **look, **arm("r", (0.4, 0.14, -0.44), **AKIMBO))),
        (134, pose(c, head=(14, 26, 6), hip=(0.07, 0, -0.08), **look,
                   **arm("r", (0.4, 0.14, -0.44), **AKIMBO))),
        (146, pose(c, head=(-20, -14, 12), **waist, **arm("r", (0.5, 0.4, -0.3), palm=UP_PALM,
                                                       grip=OPEN, pole=(0.6, -0.6, -1)))),
        (160, pose(c, head=(-16, -10, 8), **waist, **arm("r", (0.5, 0.4, -0.36), palm=UP_PALM,
                                                       grip=OPEN, pole=(0.6, -0.6, -1)))),
    ]
    # Vitória: arma o raio, atira e termina no joinha, que é a pose da folha dele.
    gather = pose(q, hip=(0, 0, -0.3), hips=(0, 4, 0), spine=(0, 26, 0), head=(0, -14, 0),
                  foot_l=(0.12, 0.02, 0), foot_r=(0.12, -0.02, 0), turn_l=14, turn_r=-14, toe_l=0,
                  toe_r=0, **both((-0.05, 0.4, -0.12), pole=(1, -0.2, -0.3), grip=FIST))
    bolt = pose(q, hip=(0.14, 0, -0.22), hips=(-34, 0, 8), spine=(-12, -4, 14), chest=(-4, -8, 8),
                head=(48, -16, -6), foot_l=(0.42, 0.2, 0), foot_r=(0.16, -0.1, 0), turn_l=38,
                turn_r=-46, toe_l=0, toe_r=0,
                **arm("l", (0.72, 0.36, 0.6), pole=(0.6, -0.6, -1), palm=(0, 0, -1), grip=POINT),
                **arm("r", (0.02, 0.34, 0.26), pole=(1, -0.8, 0.3), palm=(0, -0.3, -1), grip=POINT))
    joinha = pose(c, hip=(0.08, 0.03, -0.1), hips=(14, 0, -8), spine=(10, 2, 9), chest=(4, -6, 6),
                  head=(-12, -4, 14), foot_l=(0.12, 0.2, 0), foot_r=(0.06, -0.16, 0), toe_l=4,
                  turn_l=30, **waist, **arm("r", (0.12, 0.8, 0.16), pole=(0.8, -0.4, -1),
                                            grip=THUMB, sh=(6, 6)))
    cheer = [
        (0, gather), (6, pose(gather, hip=(0, 0, -0.36))), (12, bolt),
        (36, pose(bolt, hip=(0.18, 0, -0.26), spine=(-14, -6, 17))),
        (62, pose(bolt, hip=(0.19, 0, -0.27), spine=(-15, -6, 18), head=(44, -18, -10))),
        (72, pose(joinha, hip=(0, 0, -0.26), arm_r=(0.2, 0.3, -0.2), spine=(0, 14, 0))),
        (80, joinha), (104, pose(joinha, head=(-10, -6, 18), hip=(0.1, 0.03, -0.12))),
        (114, pose(joinha, arm_r=(0.16, 0.62, 0.04), hip=(0.05, 0.02, -0.15), head=(-8, 4, 10))),
        (121, pose(joinha, arm_r=(0.08, 0.86, 0.24), head=(-14, -10, 18))),
        (140, pose(joinha, arm_r=(0.1, 0.84, 0.2), head=(-14, -8, 16))),
    ]
    # Freada: desliza com uma perna esticada de lado, a mão no chão e o outro braço no ar.
    brake = pose(q, hip=(0.14, -0.1, -0.52), hips=(-16, 16, 10), spine=(-10, 58, 11), chest=(-4, 16, 8),
                 head=(24, -66, -17), foot_l=(0.74, 0.2, 0), foot_r=(0.2, 0.02, 0), turn_l=50, turn_r=-52,
                 toe_l=0, toe_r=22, knee_r=(1.0, 1.2), plant_r=1,
                 **arm("r", (-0.02, 0.3, -0.95), pole=(1, -0.6, 0.6), palm=(0, 0, -1), grip=OPEN),
                 **arm("l", (0.7, -0.5, 0.4), pole=(0.4, -0.6, -1), palm=(0, -1, 0), grip=OPEN))
    land = [
        (0, pose(brake, hip=(0.04, 0.06, -0.24), hips=(-24, 4, 4), spine=(-6, 12, 2), chest=(0, 4, 0),
                 head=(26, -16, 0), foot_l=(0.4, 0.3, 0), foot_r=(0.16, -0.1, 0), plant_r=0, knee_r=(0.4, 0.2),
                 **arm("r", (0.6, 0.2, 0.3), grip=OPEN), **arm("l", (0.6, 0.3, 0.3), grip=OPEN))),
        (5, brake), (15, pose(brake, hip=(0.2, -0.1, -0.56), head=(20, -60, -14))),
        (23, pose(brake, hip=(0.12, -0.06, -0.5), head=(34, -70, -18))),
        (32, pose(q, hip=(0, 0.02, -0.05), spine=(4, 0, 0), head=(4, -6, 0), toe_l=26, toe_r=34)),
        (40, q), (46, q),
    ]
    scorn = [
        (0, pose(q, hip=(0, 0, -0.3), spine=(0, 20, 0))),
        (7, pose(q, head=(58, -6, 0), spine=(20, 6, 0), hip=(0, 0, -0.12))),
        (17, pose(q, head=(56, -6, 0), spine=(20, 6, 0))),
        (23, pose(q, head=(-58, -6, 0), spine=(-16, 6, 0), hips=(8, 6, 0))),
        (34, pose(q, head=(-56, -6, 0), spine=(-16, 6, 0), hips=(8, 6, 0))),
        (40, pose(q, head=(30, -6, 0), spine=(8, 6, 0))),
        (50, pose(c, head=(0, 6, 18), hip=(0, 0, -0.1),
                  **both((0.52, 0.46, -0.16), pole=(0.6, -0.6, -1), palm=UP_PALM, grip=OPEN,
                         sh=(24, 0), bend=-20))),
        (68, pose(c, head=(4, 4, -14), hip=(0.03, 0, -0.12),
                  **both((0.56, 0.44, -0.2), pole=(0.6, -0.6, -1), palm=UP_PALM, grip=OPEN,
                         sh=(22, 0), bend=-20))),
        (78, pose(c, head=(14, 26, 8), **look, **arm("r", (0.1, 0.5, 0.16), grip=POINT))),
        (84, pose(c, head=(12, 28, 8), **look, **arm("r", (-0.2, 0.6, 0.12), grip=POINT))),
        (90, pose(c, head=(12, 24, 8), **look, **arm("r", (-0.08, 0.54, 0.28), grip=POINT))),
        (96, pose(c, head=(12, 28, 8), **look, **arm("r", (-0.2, 0.6, 0.12), grip=POINT))),
        (102, pose(c, head=(12, 24, 8), **look, **arm("r", (-0.08, 0.54, 0.28), grip=POINT))),
        (108, pose(c, head=(12, 28, 8), **look, **arm("r", (-0.2, 0.6, 0.12), grip=POINT))),
        (120, pose(c, head=(-6, 8, 0), hip=(0.02, 0, -0.2), spine=(0, 16, 0),
                   **both((0.2, 0.36, -0.7), grip=OPEN))),
        (129, pose(c, head=(-10, -26, 10), spine=(0, -14, 0), chest=(0, -8, 0), hip=(0, 0.02, -0.06),
                   **both((0.62, 0.3, 0.52), pole=(1, -0.2, -0.8), palm=(0, 0.6, 0.6), grip=OPEN,
                          sh=(14, 0)))),
        (144, pose(c, head=(-22, -18, 12), spine=(-6, -10, 0), hip=(0.04, 0.02, -0.07),
                   **both((0.6, 0.34, 0.44), pole=(1, -0.2, -0.8), palm=(0, 0.6, 0.6), grip=OPEN,
                          sh=(12, 0)))),
        (158, pose(c, head=(20, 8, -8), **waist, **arm("r", (0.4, 0.14, -0.44), **AKIMBO))),
        (186, pose(c, head=(-12, 10, 8), hip=(0.08, 0, -0.08), **waist,
                   **arm("r", (0.4, 0.14, -0.44), **AKIMBO))),
    ]
    # De mal: braço cruzado, pé batendo rápido, uma espiada por cima do ombro.
    huff = pose(c, hip=(0.06, 0, -0.09), spine=(-6, 4, 6), chest=(-4, 0, 4), head=(-26, 6, -8),
                **folded((-0.5, 0.3, -0.26), (-0.4, 0.24, -0.42), 16, 6))
    sulk = [
        (0, huff), (44, pose(huff, head=(-30, 8, -4), hip=(0.07, 0, -0.1))),
        (56, pose(huff, head=(44, 0, 6), spine=(8, 4, 6))), (78, pose(huff, head=(40, 2, 8), spine=(8, 4, 6))),
        (86, pose(huff, head=(-34, -8, -10), **shoulders(18, 16))),
        (112, huff), (124, pose(huff, tie=0, sh_l=(6, 0), head=(-10, -14, 8), chest=(2, -8, 0), **waist, **arm(
            "r", (0.62, 0.42, 0.02), pole=(0.8, -0.6, -1), palm=(0, 0.4, 0.8), grip=OPEN, sh=(10, 0)))),
        (134, pose(huff, tie=0, sh_l=(6, 0), head=(-14, 4, 4), chest=(0, 2, 0), **waist, **arm(
            "r", (0.44, 0.2, -0.82), grip=OPEN, sh=(-6, 0)))),
        (150, huff),
    ]

    def tap(f, p):
        """O pé bate rápido e o corpo inteiro vai junto."""
        down = max(math.sin(math.tau * f / 14), 0)
        side = math.sin(math.tau * f / 28)
        p["toe_l"] = (p["toe_l"][0] - 26 * down,)
        more(p, "hip", 0.012 * side, 0, 0.014 * down)
        more(p, "hips", 2 * side, 0, 2.5 * down)
        more(p, "spine_c", -3 * side, 2 * down, -2 * down)
        more(p, "head", 2 * side, 7 * down, 3 * side)
        more(p, "sh_l", 6 * down, 0)
        more(p, "sh_r", 6 * down, 0)

    marks = pose(q, hip=(0, 0.16, -0.42), hips=(0, 34, 0), spine=(0, 34, 0), head=(0, -30, 0),
                 foot_l=(0.02, 0.18, 0), foot_r=(0.03, -0.46, 0), toe_l=20, toe_r=48, turn_l=0,
                 turn_r=0, **both((0.12, 0.3, -0.98), pole=(1, -0.4, 0.4), palm=(0, 0, -1), grip=CLAW))
    launch = [
        (0, q), (7, marks), (12, pose(marks, hip=(0, 0.2, -0.24), hips=(0, 46, 0), head=(0, -44, 0))),
        (18, pose(q, hip=(0, 0.42, -0.24), hips=(-8, 36, 0), spine=(-8, 20, 0), head=(6, -40, 0),
                  foot_l=(0.02, 0.62, 0.34), foot_r=(0.03, -0.62, 0), toe_r=62, toe_l=10,
                  **arm("l", (0.3, -0.62, 0.0), grip=OPEN), **arm("r", (0.12, 0.66, 0.2), grip=OPEN))),
    ]
    # No ar ele continua correndo.
    hop = pose(q, hip=(0, 0, 0), hips=(-10, 8, 0), spine=(-14, 2, 0), head=(14, -4, 0),
               foot_l=(0.02, 0.5, 0.46), toe_l=8, foot_r=(0.02, -0.5, 0.3), toe_r=62,
               **arm("l", (0.34, -0.5, -0.2), grip=OPEN), **arm("r", (0.2, 0.62, 0.3), grip=OPEN))
    cradle = both((-0.08, 0.62, -0.26), pole=(1, -0.5, -0.6), palm=UP_PALM, grip=CLAW, sh=(6, 8))
    carry = pose(q, hip=(0, -0.04, -0.3), hips=(-30, 0, 0), spine=(22, 0, 0), chest=(6, -8, 0),
                 head=(20, -10, 0), foot_l=(0.04, 0.5, 0), foot_r=(0.1, -0.3, 0), turn_l=-10,
                 turn_r=-60, toe_r=10, toe_l=0, **cradle)
    sprint = pose(REST, hip=(0, 0.1, -0.16), hips=(0, 10, 0), spine=(0, 20, 0), chest=(0, 2, 0),
                  head=(0, -26, 0), foot_l=(-0.05, 0, 0), foot_r=(-0.05, 0, 0), turn_l=0, turn_r=0,
                  **both((0.16, 0.14, -0.5), pole=(0.35, -1, -0.5), grip=(0.25, 0, 0)))
    fast = dict(run=True, ahead=0.03, twist=12, chest=22, swing=(0.62, 0.62), up=0.34, back=0.26, cross=0.14,
                kick=0.34, lift=0.36, bob=0.07, toe=56, nod=2)
    return dict(
        idle=dict(keys=idle, frames=176, loop=True, alive=0.6, layer=bounce),
        run=dict(fast, speed=5.83, cadence=2.75, duty=(0.27, 0.27), base=sprint),
        dash=dict(fast, speed=7.6, cadence=3.4, duty=(0.24, 0.24),
                  base=pose(sprint, hip=(0, 0.2, -0.2), hips=(0, 22, 0), spine=(0, 28, 0),
                            head=(0, -42, 0))),
        haul=dict(dict(fast, chest=9, swing=(0.03, 0.03), up=0.03, back=0.0, cross=0.0), speed=8.25,
                  cadence=3.4, duty=(0.24, 0.24),
                  base=pose(sprint, hips=(0, 4, 0), spine=(0, 8, 0), head=(0, -10, 0), **cradle)),
        jab=blow_jab(), hook=blow_hook(), kick=blow_kick(), upper=blow_upper(),
        carry=dict(keys=[(0, carry), (16, pose(carry, hip=(0, -0.05, -0.33)))], frames=32, loop=True),
        cheer=dict(keys=cheer, frames=153, loop=True, alive=1.2, layer=buzz),
        land=dict(keys=land, frames=46, tight=("hip", "arm_l", "arm_r")), scorn=dict(keys=scorn, frames=190),
        sulk=dict(keys=sulk, frames=182, loop=True, layer=tap),
        launch=dict(keys=launch, frames=18, tight=("hip", "hips")),
        fall=dict(keys=[(0, hop), (6, flip(hop))], frames=12, loop=True, air=True, alive=0.0),
    )


GUARD = dict(grip=FIST, pole=(0.7, -0.5, -1))


def blow_jab():
    """Direto: o pé empurra, o quadril gira e o punho chega por último, no quadro 3."""
    wind = pose(QUICK, hip=(0, -0.08, -0.2), hips=(-34, 4, 0), spine=(-20, 6, 0), head=(44, -6, 0),
                foot_l=(0.04, 0.34, 0), foot_r=(0.08, -0.4, 0), toe_r=10,
                **arm("r", (0.3, -0.16, -0.1), **GUARD), **arm("l", (0.04, 0.62, 0.1), **GUARD))
    hit = pose(wind, hip=(0, 0.26, -0.26), hips=(22, 10, 4), spine=(30, 14, 6), head=(-34, -14, 0),
               toe_r=52, turn_r=-6, **arm("r", (-0.12, 1.0, 0.12), sh=(6, 14), **GUARD),
               **arm("l", (0.24, 0.02, -0.12), **GUARD))
    return dict(tight=("arm_r", "hips", "hip"), alive=0.0, frames=26, keys=[
        (0, wind), (3, hit), (6, pose(hit, hip=(0, 0.32, -0.3), spine=(42, 18, 8), arm_r=(-0.3, 0.95, 0.06))),
        (13, pose(QUICK, hip=(0, 0.14, -0.22), hips=(4, 8, 0), spine=(10, 12, 0),
                  arm_r=(0.06, 0.5, 0.0), foot_l=(0.04, 0.34, 0), foot_r=(0.08, -0.4, 0))),
        (26, QUICK)])


def blow_hook():
    """Cruzado de esquerda: o braço vem dobrado, na altura do queixo, puxado pelo corpo."""
    wind = pose(QUICK, hip=(-0.06, 0, -0.24), hips=(26, 4, -6), spine=(26, 8, -8), head=(-46, -8, 0),
                foot_l=(0.12, 0.2, 0), foot_r=(0.12, -0.3, 0), turn_l=30,
                **arm("l", (0.76, -0.16, 0.0), pole=(0.6, -1, 0.3), palm=(-0.3, 0, -1), grip=FIST),
                **arm("r", (0.1, 0.42, 0.12), **GUARD))
    hit = pose(wind, hip=(0.06, 0.12, -0.2), hips=(-34, 6, 8), spine=(-34, 8, 10), head=(56, -10, 0),
               toe_l=40, turn_l=-30, arm_l=(0.24, 0.9, 0.2), pole_l=(1, -0.1, 0.5), sh_l=(12, 14),
               arm_r=(0.3, 0.1, 0.0))
    return dict(tight=("arm_l", "hips", "hip"), alive=0.0, frames=26, keys=[
        (0, wind), (3, hit), (7, pose(hit, hips=(-46, 6, 10), spine=(-42, 10, 12), arm_l=(-0.28, 0.76, 0.14))),
        (14, pose(QUICK, hip=(0.03, 0.06, -0.24), hips=(-30, 8, 0), spine=(-10, 12, 0),
                  arm_l=(0.0, 0.5, -0.2), foot_l=(0.12, 0.2, 0), foot_r=(0.12, -0.3, 0))),
        (26, QUICK)])


def blow_kick():
    """Chute alto em giro: o joelho sobe dobrado, a canela estala e o corpo cai para trás."""
    wind = pose(QUICK, hip=(-0.04, 0, -0.1), hips=(8, -6, -8), spine=(-20, 0, 0), head=(10, 0, 0),
                foot_l=(0.02, 0.06, 0), turn_l=40, toe_l=10, foot_r=(0.16, 0.16, 0.5), toe_r=30,
                knee_r=(0.4, 0.3), **arm("r", (0.3, 0.5, 0.1), **GUARD),
                **arm("l", (0.2, 0.4, 0.05), **GUARD))
    hit = pose(wind, hip=(-0.06, -0.06, -0.02), hips=(58, -30, -26), spine=(-34, -4, -6),
               head=(-30, 18, 20), turn_l=80, toe_l=26, foot_r=(-0.1, 0.96, 0.98), toe_r=44,
               knee_r=(0.8, 0.4), arm_r=(0.72, -0.4, -0.1), arm_l=(0.3, 0.45, -0.1))
    return dict(tight=("hips", "hip"), alive=0.0, frames=26, keys=[
        (0, wind), (3, hit),
        (7, pose(hit, hips=(92, -26, -22), foot_r=(-0.6, 0.76, 0.86), arm_r=(0.8, -0.2, 0.1))),
        (14, pose(QUICK, hip=(0, 0.02, -0.18), hips=(50, 2, 0), spine=(-20, 10, 0), head=(-24, -6, 0),
                  foot_l=(0.02, 0.06, 0), turn_l=50, foot_r=(-0.1, 0.4, 0.2), turn_r=20)),
        (26, pose(QUICK, foot_l=(0.02, 0.06, 0)))])


def blow_upper():
    """Gancho por baixo: agacha torcido e sobe inteiro atrás do punho, até sair do calcanhar."""
    wind = pose(QUICK, hip=(0.08, -0.02, -0.44), hips=(-26, 8, 8), spine=(-24, 22, 12),
                head=(30, -26, 0), foot_l=(0.1, 0.22, 0), foot_r=(0.12, -0.2, 0), toe_r=10,
                **arm("r", (0.2, 0.2, -0.72), pole=(0.6, -1, 0), palm=UP_PALM, grip=FIST),
                **arm("l", (0.1, 0.44, 0.1), **GUARD))
    hit = pose(wind, hip=(-0.02, 0.12, 0.0), hips=(26, -6, -6), spine=(26, -14, -8),
               head=(-20, -24, 0), toe_l=34, toe_r=56, turn_r=-8,
               **arm("r", (-0.04, 0.52, 0.8), pole=(0.7, -0.2, -1), palm=(-0.2, -1, 0), sh=(16, 8), grip=FIST),
               **arm("l", (0.36, -0.1, -0.3), **GUARD))
    return dict(tight=("arm_r", "hips", "hip"), alive=0.0, frames=26, keys=[
        (0, wind), (3, hit), (8, pose(hit, spine=(38, -20, -12), arm_r=(-0.2, 0.2, 0.98), hip=(-0.04, 0.12, 0.03))),
        (16, pose(QUICK, hip=(0, 0.04, -0.24), arm_r=(0.2, 0.5, 0.1))), (26, QUICK)])


# ---------------------------------------------------------------- Meteoro

SLABS = dict(pole=(1, -0.7, 0.2), palm=(-0.8, -0.6, 0), grip=(0.75, 0, 0))
TITAN = pose(
    REST, hip=(0.03, 0, -0.04), hips=(6, -2, -3), spine=(-4, 0, 2), chest=(-3, -12, 3),
    head=(4, 6, -2), foot_l=(0.2, 0.06, 0), foot_r=(0.2, -0.08, 0), turn_l=26, turn_r=-30,
    **both((0.72, 0.14, -0.56), **SLABS))

## Braços cruzados na medida dele: peito fundo e braço grosso.
CROSSED = ((-0.64, 0.42, -0.2), (-0.58, 0.32, -0.4), 32)


def meteoro():
    m = TITAN
    # Nunca os dois braços iguais: uma mão na cintura, a outra solta, e o peso num pé só.
    belt = dict(pole=(1, -0.6, 0.1), palm=(-0.6, -0.7, -0.4), grip=FIST)
    loose = dict(pole=(1, -0.8, 0.2), palm=(-1, -0.3, 0), grip=(0.7, 0, 0))
    proud = pose(m, hip=(-0.07, 0, -0.06), hips=(10, -2, 5), spine=(-6, 0, -4), chest=(-6, -12, -4),
                 **arm("l", (0.44, 0.14, -0.44), **belt), **arm("r", (0.5, 0.14, -0.78), **loose))
    lazy = pose(m, hip=(0.07, 0, -0.06), hips=(-8, -2, -5), spine=(5, 0, 4), chest=(5, -12, 4),
                **arm("r", (0.44, 0.14, -0.44), **belt), **arm("l", (0.52, 0.06, -0.78), **loose))
    palm_ = {**arm("l", (-0.3, 0.62, -0.34), pole=(1, -0.2, -0.2), palm=(-0.5, -0.8, 0.2),
                   grip=(0.25, 0, 0)),
             **arm("r", (-0.24, 0.66, -0.32), pole=(1, -0.2, -0.2), grip=FIST)}
    idle = [
        (0, proud),
        (56, pose(proud, chest=(-8, -18, -4), head=(24, 2, 4), hip=(-0.08, 0, -0.06))),
        (104, pose(proud, chest=(-6, -12, -3), head=(28, 4, 5), hip=(-0.07, 0, -0.07))),
        # Soca a palma da mão duas vezes: está com pressa de aparecer.
        (124, pose(proud, spine=(6, 6, 0), head=(6, 8, 0), **{**palm_, "arm_r": (0.24, 0.5, -0.24)})),
        (132, pose(proud, spine=(-2, 8, 0), head=(0, 10, 0), hip=(0, 0, -0.07), **palm_)),
        (142, pose(proud, spine=(8, 4, 0), head=(-4, 4, 0), **{**palm_, "arm_r": (0.28, 0.48, -0.2)})),
        (149, pose(proud, spine=(-4, 9, 0), head=(-8, 6, 0), hip=(0, 0, -0.08), **palm_)),
        (166, pose(proud, spine=(-2, 6, 0), head=(-20, 4, 3), hip=(-0.03, 0, -0.06), **palm_)),
        (190, pose(lazy, head=(-26, 4, -5))), (216, pose(lazy, head=(-30, 2, -6), chest=(6, -18, 5))),
    ]
    gather = pose(m, hip=(0, 0, -0.2), hips=(0, 4, 0), spine=(0, 24, 0), chest=(0, 8, 0),
                  head=(0, -10, 0), **both((0.2, 0.62, -0.5), pole=(1, 0, 0.2), grip=FIST, sh=(4, 12)))
    guns = pose(m, hip=(0.04, 0, -0.06), hips=(10, 0, -5), spine=(8, -8, 5), chest=(4, -16, 5),
                head=(44, -8, -8), **both((0.6, 0.06, 0.46), pole=(1, 0, -0.5), palm=(-1, 0, 0),
                                          grip=FIST, sh=(6, 0), bend=22))
    crab = pose(m, hip=(-0.03, 0.04, -0.2), hips=(-10, 6, 4), spine=(-6, 26, -4), chest=(0, 10, 0),
                head=(-8, -22, 6), foot_l=(0.2, 0.2, 0),
                **both((0.06, 0.62, -0.42), pole=(1, 0.1, 0.4), palm=(-1, 0, 0), grip=FIST,
                       sh=(18, 14), bend=20))
    star = pose(m, hip=(0.1, 0, -0.07), hips=(-10, 0, -8), spine=(-8, -4, 10), chest=(-4, -14, 8),
                head=(-20, -24, -10), foot_l=(0.26, 0.16, 0), toe_l=14,
                **arm("r", (0.3, 0.16, 0.9), pole=(1, -0.3, -0.2), palm=FRONT_PALM, grip=POINT, sh=(8, 0)),
                **arm("l", (0.5, 0.2, -0.5), pole=(1, -0.5, 0.15), palm=(-0.6, -0.7, -0.4), grip=FIST))
    cheer = [
        (0, gather), (18, pose(gather, hip=(0, 0, -0.26), spine=(0, 30, 0))), (32, guns),
        (50, pose(guns, chest=(6, -20, 6), head=(46, -10, -9))),
        (70, pose(flip(guns), foot_l=guns["foot_l"], foot_r=guns["foot_r"])),
        (90, pose(flip(guns), foot_l=guns["foot_l"], foot_r=guns["foot_r"], chest=(-6, -20, -6))),
        (106, pose(crab, hip=(0, 0, -0.1), spine=(0, 0, 0), arm_l=(0.7, 0.3, 0.0), arm_r=(0.7, 0.3, 0.0))),
        (118, crab), (142, pose(crab, spine=(-6, 32, -4), hip=(-0.03, 0.04, -0.24))),
        (160, star), (175, pose(star, hip=(0.13, 0, -0.09), spine=(-9, -7, 13), arm_r=(0.46, 0.2, 0.84))),
        (188, pose(star, hip=(0.11, 0, -0.07), chest=(-4, -18, 6), arm_r=(0.2, 0.14, 0.95))),
        (202, pose(star, hip=(0.13, 0, -0.09), spine=(-9, -7, 13), arm_r=(0.44, 0.2, 0.85))),
    ]
    # Pouso: joelho e punho no chão; o braço de trás abre e a cabeça sobe por último.
    kneel = pose(m, hip=(0, 0.02, -0.54), hips=(16, 6, 2), spine=(14, 46, 12), chest=(6, 10, 8),
                 head=(-20, -10, -10), foot_l=(0.24, 0.42, 0), foot_r=(0.14, -0.5, 0.02), toe_r=56,
                 turn_l=20, turn_r=-10, plant_r=1,
                 **arm("r", (0.14, 0.42, -0.96), pole=(1, -0.3, 0.2), palm=(-0.2, -1, 0), grip=FIST),
                 **arm("l", (0.87, -0.42, 0.1), pole=(0.2, -1, 0.4), palm=(0, 0.2, -1), grip=(0.3, 0, 0)))
    land = [
        (0, pose(kneel, hip=(0, 0, -0.24), spine=(4, 18, 0), head=(-6, 10, 0), plant_r=0,
                 **arm("r", (0.5, 0.3, 0.4), pole=(1, -0.4, -0.3), grip=FIST))),
        (4, pose(kneel, hip=(0, 0.03, -0.6), spine=(16, 54, 12), head=(-20, 6, 0))), (12, kneel),
        (22, pose(kneel, head=(-14, -44, -8), hip=(0, 0.02, -0.55))),
        (30, pose(kneel, head=(-14, -48, -8), hip=(0, 0.02, -0.54))),
        (46, pose(m, hip=(0, 0, -0.1), spine=(0, 8, 0), foot_l=(0.2, 0.3, 0), foot_r=(0.2, -0.08, 0))),
    ]
    # Depois do impacto: a fumaça abre com ele de joelho, respirando. A cabeça sobe, depois o corpo.
    down = pose(kneel, head=(-16, 12, -4), chest=(6, 14, 8), hip=(0, 0.02, -0.56))
    looks = pose(kneel, head=(-14, -46, -8), chest=(6, 6, 8), hip=(0, 0.02, -0.54))
    rise = [
        (0, pose(down, hip=(0, 0.03, -0.6), spine=(14, 50, 12))), (26, down),
        (44, pose(down, chest=(6, 4, 8), head=(-15, 6, -4), hip=(0, 0.02, -0.53), **shoulders(10, 0))),
        (62, down), (80, looks), (92, pose(looks, head=(-12, -50, -8))),
        (106, pose(kneel, hip=(0.05, 0.12, -0.34), spine=(8, 34, 2), chest=(4, 8, 2), head=(-6, -34, 0),
                   foot_r=(0.15, -0.44, 0.03), toe_r=62, plant_r=0,
                   **arm("r", (0.3, 0.3, -0.86), pole=(1, -0.4, 0.2), palm=(-0.4, -0.8, 0), grip=FIST),
                   **arm("l", (0.74, -0.2, -0.36), pole=(0.6, -1, 0.3), grip=(0.4, 0, 0)))),
        (118, pose(m, hip=(0.06, 0.1, -0.16), spine=(2, 20, 0), chest=(2, 6, 0), head=(0, -20, 0),
                   foot_l=(0.22, 0.3, 0), foot_r=(0.17, -0.1, 0.1), toe_r=34,
                   **both((0.56, 0.06, -0.74), pole=(1, -0.6, 0.2), grip=(0.7, 0, 0)))),
        (128, pose(m, hip=(-0.02, 0.06, -0.1), spine=(0, 4, 0), chest=(0, -8, 0), head=(0, -12, 0),
                   foot_l=(0.22, 0.3, 0), foot_r=(0.24, 0.0, 0), sh_l=(4, -6), sh_r=(4, -6))),
        (140, pose(proud, hip=(-0.05, 0.05, -0.05), chest=(-6, -24, -4), head=(10, -20, 4),
                   foot_l=(0.22, 0.3, 0), foot_r=(0.24, 0.0, 0), sh_l=(8, -8), sh_r=(8, -8))),
        (156, pose(proud, hip=(-0.06, 0.05, -0.07), foot_l=(0.22, 0.3, 0), foot_r=(0.24, 0.0, 0))),
    ]
    face = arm("r", (-0.34, 0.62, 0.1), pole=(1, 0.2, -0.9), palm=(0.0, -1, 0.1), grip=(0.3, 0, 0), bend=16)
    scorn = [
        (0, pose(m, hip=(0, 0, -0.24), spine=(0, 20, 0), head=(0, -10, 0))),
        (22, pose(proud, head=(40, 6, -4), spine=(12, 0, 3))),
        (48, pose(proud, head=(-40, 6, 4), spine=(-14, 0, 0), hip=(-0.04, 0, -0.05))),
        # Enche o peito e solta.
        (66, pose(proud, chest=(0, -26, 0), head=(0, -12, 0), sh_l=(12, -6), sh_r=(12, -6), hip=(0, 0, -0.02))),
        (84, pose(m, chest=(0, 8, 0), spine=(0, 16, 0), head=(0, 22, 0), hip=(0, 0, -0.12),
                  **both((0.62, 0.24, -0.68), grip=OPEN, sh=(-8, 6)))),
        (100, pose(m, spine=(6, 16, 0), chest=(4, 6, 0), head=(-8, 26, 0), hip=(0.02, 0, -0.1), **face)),
        (110, pose(m, spine=(6, 17, 0), chest=(4, 6, 0), head=(-20, 28, 0), hip=(0.02, 0, -0.1), **face)),
        (120, pose(m, spine=(6, 17, 0), chest=(4, 6, 0), head=(6, 28, 0), hip=(0.02, 0, -0.1), **face)),
        (130, pose(m, spine=(6, 16, 0), chest=(4, 6, 0), head=(-14, 26, 0), hip=(0.02, 0, -0.1), **face)),
        (142, pose(proud, head=(10, -4, 6), spine=(10, 4, 0),
                   **arm("r", (0.2, 0.7, 0.3), pole=(1, -0.2, -0.7), palm=FRONT_PALM, grip=POINT, bend=-10))),
        (149, pose(proud, head=(14, -4, 8), **arm("r", (0.36, 0.7, 0.3), pole=(1, -0.2, -0.7),
                                                palm=FRONT_PALM, grip=POINT))),
        (156, pose(proud, head=(6, -4, 4), **arm("r", (0.1, 0.72, 0.3), pole=(1, -0.2, -0.7),
                                               palm=FRONT_PALM, grip=POINT))),
        (163, pose(proud, head=(14, -4, 8), **arm("r", (0.36, 0.7, 0.3), pole=(1, -0.2, -0.7),
                                                palm=FRONT_PALM, grip=POINT))),
        (178, proud), (190, pose(proud, chest=(-4, -16, 3))),
    ]
    # De mal: joga o quadril para um lado de nariz em pé, espia, é pego espiando e troca de perna.
    snub = pose(m, hip=(0.12, 0, -0.08), hips=(-8, 0, -7), spine=(-8, -2, 8), chest=(-6, -14, 5),
                head=(-34, -14, -6), foot_l=(0.26, 0.2, 0), foot_r=(0.2, -0.04, 0), turn_l=44,
                **folded(*CROSSED, 4))
    turned = pose(snub, hip=(-0.12, 0, -0.08), hips=(8, 0, 7), spine=(8, -2, -8), chest=(6, -16, -5),
                  head=(38, -16, 8), foot_l=(0.2, -0.04, 0), foot_r=(0.26, 0.2, 0), turn_l=26, turn_r=-44)
    sulk = [
        (0, snub), (38, pose(snub, head=(-38, -20, -3), chest=(-8, -24, 5), **shoulders(12, 32))),
        (54, pose(snub, chest=(-4, -8, 4))),
        (70, pose(snub, head=(34, 12, 10), spine=(8, 10, 5), chest=(6, -4, 3), hip=(0.09, 0, -0.12))),
        (96, pose(snub, head=(42, 8, 14), spine=(10, 12, 3), chest=(8, -2, 2), hip=(0.07, 0, -0.13))),
        (112, pose(turned, head=(44, -24, 12), chest=(8, -24, -5), **shoulders(16, 32))),
        (150, turned), (178, pose(turned, head=(30, -20, 4), hips=(6, 0, 5))),
        # Suspiro: enche e murcha.
        (194, pose(turned, chest=(6, -28, -4), hip=(-0.12, 0, -0.03), **shoulders(18, 32))),
        (214, pose(turned, chest=(4, 4, -3), spine=(4, 14, -4), head=(12, 20, 2), hip=(-0.08, 0, -0.14),
                   **shoulders(-10, 32))),
        (232, pose(snub, head=(-20, 6, 0), chest=(-4, -4, 4), hip=(0.06, 0, -0.1))),
    ]

    def stomp(f, p):
        """Com a perna trocada, o pé livre bate no chão: sobe devagar, cai de uma vez."""
        lap = (f - 122) / 20
        if not 0 <= lap < 3:
            return
        up = math.sin(math.pi * min(lap % 1 / 0.75, 1)) ** 1.5
        hit = max(1 - abs(lap % 1 - 0.8) / 0.2, 0)
        p["toe_r"] = (p["toe_r"][0] - 24 * up,)
        more(p, "hip", 0, 0, 0.012 * up - 0.02 * hit)
        more(p, "head", -4 * hit, 6 * hit, 0)
        for low in "lr":
            more(p, "sh_" + low, 3 * up - 4 * hit, 0)

    fly = pose(m, hip=(0, 0, 0), hips=(-8, -4, 0), spine=(-6, -10, 0), chest=(-6, -10, 0),
               head=(6, -22, 0), foot_l=(0.04, 0.22, 0.42), toe_l=50, foot_r=(0.02, -0.1, 0.04), toe_r=68,
               **arm("r", (0.14, 0.2, 0.96), pole=(1, -0.3, 0), palm=FRONT_PALM, grip=FIST, sh=(10, 0)),
               **arm("l", (0.6, -0.16, -0.64), **SLABS))
    crouch = pose(m, hip=(0, -0.06, -0.44), spine=(0, 36, 0), chest=(0, 8, 0), head=(0, -34, 0), toe_l=10,
                  toe_r=16, **both((0.6, -0.4, -0.62), pole=(1, -0.4, 0.5), grip=FIST))
    drop = pose(m, hip=(0, 0, 0), hips=(8, -6, 0), spine=(-6, -4, 0), chest=(0, -14, 0), head=(0, 26, 0),
                foot_l=(0.08, 0.26, 0.4), toe_l=30, foot_r=(0.06, -0.12, 0.05), toe_r=60,
                **arm("r", (0.66, 0.24, 0.42), pole=(1, -0.4, -0.3), grip=FIST),
                **arm("l", (0.82, -0.2, 0.06), pole=(1, -0.6, 0), grip=(0.5, 0, 0)))
    return dict(
        idle=dict(keys=idle, frames=240, loop=True, alive=1.6),
        cheer=dict(keys=cheer, frames=220, loop=True, alive=1.2),
        land=dict(keys=land, frames=46, tight=("hip", "arm_l", "arm_r")),
        rise=dict(keys=rise, frames=156, alive=1.4),
        scorn=dict(keys=scorn, frames=190),
        sulk=dict(keys=sulk, frames=250, loop=True, alive=1.4, layer=stomp),
        orbit=dict(keys=orbit(), frames=ORBIT, air=True, alive=0.0, layer=drift),
        dive=dict(keys=[(0, DIVER)], frames=52, loop=True, air=True, alive=0.0, layer=burn),
        launch=dict(keys=[(0, m), (10, crouch), (13, crouch), (18, fly),
                          (46, pose(fly, spine=(-2, -14, 0), foot_l=(0.04, 0.14, 0.32), hips=(6, -8, 0)))],
                    frames=46, tight=("hip", "arm_r"), air=True),
        fall=dict(keys=[(0, drop), (15, pose(drop, foot_l=(0.1, 0.2, 0.34), hips=(2, -8, 3),
                                            arm_l=(0.8, -0.3, 0.2), arm_r=(0.72, 0.1, 0.34)))],
                  frames=30, loop=True, air=True),
    )


# Os quadros da cena de heroes/meteor/meteor_orbit.gd.
CALLS, WAKE, RISE, DIVE, ORBIT = (84, 116, 148), 172, 204, 238, 336
# De cabeça para baixo, punho na frente; quem vira o corpo é a cena.
DIVER = pose(
    TITAN, hip=(0, 0, 0), hips=(8, -4, 0), spine=(8, -10, 0), chest=(4, -10, 0), head=(-10, -30, 0),
    foot_l=(0.0, 0.02, 0.09), foot_r=tail(9, 0.02), toe_l=76, toe_r=80, turn_l=6, turn_r=-6,
    **arm("r", (0.04, 0.16, 0.97), pole=(1, -0.3, 0), palm=FRONT_PALM, grip=FIST, sh=(14, 0)),
    **arm("l", (0.34, -0.22, -0.84), pole=(1, -0.9, 0), palm=(-0.8, -0.6, 0), grip=FIST))


def orbit():
    """Dorme boiando de braços cruzados, resmunga a cada chamada, acorda, abre os braços e mergulha."""
    nap = pose(
        TITAN, hip=(0, 0, 0), hips=(6, -5, -5), spine=(-5, 4, 4), chest=(-3, 2, 3), head=(12, 12, -10),
        foot_l=(0.02, 0.1, 0.05), foot_r=(0.0, -0.24, 0.19), toe_l=64, toe_r=74, turn_l=10, turn_r=-16,
        **folded(*CROSSED))
    other = pose(nap, hips=(-7, -3, 5), spine=(4, 5, -4), head=(-15, 12, 10), foot_l=(0.05, -0.12, 0.1),
                 foot_r=(0.03, -0.08, 0.06))
    full = pose(nap, hips=(0, -4, 0), spine=(0, 0, 0), chest=(0, -14, 0), head=(-2, 8, 2),
                foot_l=(0.02, 0.0, 0.04), foot_r=(0.0, -0.18, 0.12), **shoulders(8, 32))
    awake = pose(full, chest=(0, -13, 0), head=(-4, 3, -3), **shoulders(4, 32))
    a, b, c = CALLS
    curl = pose(nap, tie=0, hips=(-10, 26, 0), spine=(-8, 30, 0), chest=(0, 10, 0), head=(0, 6, 0),
                foot_l=(0.04, 0.2, 0.46), foot_r=(0.04, 0.02, 0.38), toe_l=40, toe_r=60,
                **both((0.46, -0.3, -0.5), pole=(1, -0.8, 0.4), palm=(-0.8, -0.6, 0), grip=FIST, sh=(6, -8)))
    burst = pose(DIVER, hips=(0, -16, 0), spine=(0, -22, 0), chest=(0, -18, 0), head=(0, -24, 0),
                 foot_l=tail(26, 0.02), foot_r=tail(36, 0.05), arm_l=(0.7, -0.3, -0.5))
    return [
        (0, nap), (46, pose(nap, hips=(9, -8, -7), foot_l=(0.02, 0.2, 0.1), foot_r=(0.0, -0.34, 0.3))),
        (a, nap),
        # Primeira chamada: leva um susto e volta a dormir, virado para o outro lado.
        (a + 9, pose(nap, head=(5, 0, -1), chest=(-3, -5, 3), **shoulders(10, 32))),
        (a + 27, other), (b, other),
        # Segunda: diz que não com a cabeça, sem abrir os olhos.
        (b + 8, pose(other, head=(18, 9, 4))), (b + 17, pose(other, head=(-22, 9, 8))),
        (b + 25, pose(other, head=(8, 11, 4))), (c, pose(other, head=(-4, 12, 5))),
        # Terceira: respira fundo.
        (c + 16, full), (WAKE, pose(full, head=(0, 10, 0))), (WAKE + 7, awake),
        (WAKE + 20, pose(awake, head=(5, 5, 4), chest=(0, -9, 0))), (RISE, pose(awake, head=(2, 6, 2))),
        (RISE + 10, curl), (RISE + 22, burst), (DIVE, DIVER), (ORBIT, DIVER),
    ]


def drift(f, p):
    """Sem peso: o fôlego do sono sobe o corpo todo e as pernas vêm atrás. Depois, o fogo sacode."""
    calm = 1 - min(max((f - CALLS[2]) / 14, 0), 1)
    wave = lambda late: calm * math.sin(math.tau * (f / 132 - late))  # noqa: E731
    more(p, "chest", 0, -7 * wave(0.0), 0)
    more(p, "head", 0, 5 * wave(0.12), 2 * wave(0.3))
    for low, late in (("l", 0.05), ("r", 0.1)):
        more(p, "sh_" + low, 7 * wave(late), 0)
        more(p, "foot_" + low, 0, 0.05 * wave(late * 4 + 0.2), 0.02 * wave(late * 4 + 0.3))
    burn(f, p, min(max((f - RISE - 18) / 40, 0), 1))


def burn(f, p, much=1.0):
    """O ar bate nele: tronco treme pouco, pernas e braço solto balançam mais e fora de tempo."""
    wave = lambda lap, late: much * math.sin(math.tau * (f / lap - late))  # noqa: E731
    more(p, "hips", 3 * wave(26, 0.0), 0, 3 * wave(52, 0.0))
    more(p, "spine_c", 4 * wave(26, 0.15), 1.5 * wave(13, 0.0), 0)
    more(p, "head", 3 * wave(26, 0.4), 2 * wave(13, 0.3), 0)
    more(p, "arm_l", 0.06 * wave(26, 0.3), 0.07 * wave(13, 0.2), 0.0)
    more(p, "arm_r", 0.03 * wave(26, 0.2), 0.02 * wave(13, 0.1), 0.0)
    for low, late in (("l", 0.35), ("r", 0.85)):
        more(p, "foot_" + low, 0.02 * wave(52, late), 0.08 * wave(26, late), 0.02 * wave(26, late + 0.2))


def more(p, name, *by):
    p[name] = tuple(a + b for a, b in zip(p[name], by))


STYLES = {
    "shark": dict(clips=shark, body=dict(spring=0.92, damp=0.9, late=1.25, sway=1.6)),
    "quickstep": dict(clips=quickstep, body=dict(spring=1.35, damp=0.85, late=0.8, breath=0.8)),
    "meteoro": dict(clips=meteoro, body=dict(spring=0.8, damp=1.15, late=1.35, breath=1.3, sway=1.7, shoulder=0.7)),
}
