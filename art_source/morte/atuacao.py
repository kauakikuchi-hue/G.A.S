"""As atuações da cena de morte: cada clipe é a cena inteira de quem morre, quadro a quadro.

Os quadros são os mesmos de ui/kill_cam/kill_cam.gd (o golpe cai em IMPACT). Os três corpos têm o
mesmo esqueleto, então um arquivo só, sem malha, serve a todos: ui/kill_cam/acting.glb.

    blender -b --factory-startup --python art_source/morte/atuacao.py

`raiz` move o corpo inteiro depois da pose: direita, frente, cima, giro, inclina, tomba, em volta do
quadril. O personagem olha para a câmera; a direita dele é a esquerda da tela, de onde vem o golpe.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(HERE, "..", "agente_1"))
sys.dont_write_bytecode = True
import anim_chibi as chibi  # noqa: E402

HIP = 0.33
# Quem é leve chega depois e passa do ponto: rigidez e amortecimento por canal.
LAG = {"cabeca": (0.34, 0.62), "mao_d": (0.30, 0.58), "mao_e": (0.30, 0.58), "tronco": (0.5, 0.7)}

BASE = {**chibi.STANCE, "raiz": (0, 0, 0, 0, 0, 0), "duro": 0.0}
UP, DOWN, FRONT = (0, 0.1, 1), (0, 0.35, -1), (0, 1, 0)


def right(d, f, c, fingers=DOWN, palm=(-1, 0, 0), grip=0.4):
    return ((d, f, c), fingers, palm, grip)


def left(d, f, c, fingers=DOWN, palm=(-1, 0, 0), grip=0.4):
    """Tudo escrito como se fosse a direita; aqui se espelha."""
    return ((-d, f, c), (-fingers[0], *fingers[1:]), (-palm[0], *palm[1:]), grip)


def pose(on=None, **changes):
    return {**(on or CALM), **changes}


CALM = {
    **BASE,
    "quadril": (0.0, 0.0, -0.012), "tronco": (0, 4, 0),
    "mao_d": right(0.195, 0.05, 0.31), "mao_e": left(0.195, 0.05, 0.31),
    "pe_d": (0.085, -0.01, 0, -14), "pe_e": (-0.085, 0.01, 0, 14),
    "cotovelo_d": (0.8, -0.6, -0.3), "cotovelo_e": (0.8, -0.6, -0.3),
}
# Distraído, olhando para o lado errado.
AWAY = pose(quadril=(-0.022, 0, -0.018), bacia=(6, 0, -3), tronco=(12, 3, 3), cabeca=(38, 2, 0))
AWAY2 = pose(quadril=(-0.026, 0, -0.024), bacia=(8, 0, -4), tronco=(17, 5, 3), cabeca=(46, 7, -4),
             mao_e=left(0.15, 0.13, 0.40, (0.2, 1, 0.2), (-0.4, 0, -1), 0.5))
# O susto: vê, encolhe, pula, cai na defensiva.
SEES = pose(quadril=(0, 0, -0.02), tronco=(-14, 2, 0), cabeca=(-66, -4, 0))
SHRINK = pose(quadril=(0, -0.01, -0.095), tronco=(-10, 20, 0), cabeca=(-58, 10, 0),
              mao_d=right(0.16, 0.11, 0.40, (0, 1, 0.5), grip=0.9), mao_e=left(0.16, 0.11, 0.40, (0, 1, 0.5), grip=0.9))
LEAP = pose(raiz=(-0.02, 0, 0.115, 0, 0, -7), quadril=(0, 0, 0.01), tronco=(-12, -12, 0), cabeca=(-62, -12, 0),
            mao_d=right(0.27, 0.02, 0.72, (0.45, 0.1, 1), (-0.2, 1, 0), 0.0),
            mao_e=left(0.27, 0.02, 0.72, (0.45, 0.1, 1), (-0.2, 1, 0), 0.0),
            pe_d=(0.13, 0.02, 0.05, -34, 30), pe_e=(-0.13, 0.03, 0.07, 34, 30))
LAND = pose(raiz=(-0.05, 0, 0, 0, 0, -4), quadril=(-0.01, -0.02, -0.075), tronco=(-16, 12, -8), cabeca=(-60, 4, -6),
            mao_d=right(0.15, 0.20, 0.60, (0.1, 0.3, 1), (0.5, 1, 0), 0.0),
            mao_e=left(0.05, 0.23, 0.55, (0.1, 0.3, 1), (-0.3, 1, 0), 0.0),
            pe_d=(0.12, 0.02, 0, -20), pe_e=(-0.13, -0.02, 0, 30))


def startle(at):
    """Os 24 quadros antes do golpe."""
    return [
        (at - 24, AWAY2, "suave"), (at - 21, SEES, "sai"), (at - 16, pose(SEES, cabeca=(-68, -7, 0)), "linear"),
        (at - 13, SHRINK, "sai"), (at - 8, LEAP, "sai"), (at - 3, LAND, "entra"),
    ]


def bored(until):
    return [(0, AWAY, ""), (min(12, until - 1), AWAY2, "suave")]


def steps(start, end, pace, path, arms, lean=18.0):
    """Corrida de desenho: `path(t)` dá direita, frente e giro; `arms(k)` as mãos de cada passo."""
    keys = []
    count = max(1, round((end - start) / pace))
    for k in range(count * 2 + 1):
        t = k / (count * 2)
        d, f, giro = path(t)
        side = 1 if (k // 2) % 2 == 0 else -1
        contact = k % 2 == 0
        front, back = (0.10, 0.0, 8), (-0.13, 0.05, 45)
        if not contact:
            front, back = (-0.02, 0.0, 0), (0.0, 0.105, 25)
        foot = {side: front, -side: back}
        keys.append((round(start + (end - start) * t), pose(
            arms(k), raiz=(d, f, 0.0 if contact else 0.028, giro, 0, 0),
            quadril=(0, 0.02, -0.05 if contact else -0.02), bacia=(-12 * side * contact, lean * 0.5, 0),
            tronco=(14 * side * contact, lean, 0),
            pe_d=(0.055, foot[1][0], foot[1][1], 0, foot[1][2]),
            pe_e=(-0.055, foot[-1][0], foot[-1][1], 0, foot[-1][2]),
        ), "linear" if k else "sai"))
    return keys


# Deitado: as pernas e o tronco esticados, o quadril na altura do corpo no chão.
def lying(giro, back=True, d=0.0, f=0.0, side=0.0, height=0.105, **changes):
    angle = -90 if back else 90
    base = pose(
        quadril=(0, 0, 0), tronco=(0, 0, 0), cabeca=(12, -6, 0),
        mao_d=right(0.30, -0.02, 0.42, (1, 0, -0.3), (0, 1, 0), 0.2),
        mao_e=left(0.29, -0.02, 0.58, (1, 0, 0.3), (0, 1, 0), 0.2),
        pe_d=(0.115, 0.0, 0.0, -30, 20), pe_e=(-0.105, 0.02, 0.0, 26, 20),
    )
    return {**base, "raiz": (d, f, height - HIP, giro, angle, side), **changes}


# --- Mordida: perde a cabeça, procura por ela e tropeça nela -----------------------------------
def bite(body):
    hit = 46
    flung = pose(raiz=(-0.10, 0, 0.03, -20, 0, -20), tronco=(-30, -8, -26), cabeca=(-40, 0, -20),
                 mao_d=right(0.36, 0.03, 0.62, (1, 0, 0.4), (0, 1, 0), 0), mao_e=left(0.02, 0.23, 0.62, (-0.6, 1, 0.4), (0, 1, 0), 0),
                 pe_d=(0.13, 0.0, 0.05, -10, 30), pe_e=(-0.10, 0.0, 0.0, 20))

    def whirl(d, giro, tomba, foot):
        return pose(raiz=(d, 0, 0, giro, 0, tomba), quadril=(0, 0, -0.05), tronco=(18, 6, 0),
                    mao_d=right(0.33, 0.06, 0.52, (1, 0, 0), (0, 0, -1), 0), mao_e=left(0.33, 0.0, 0.50, (1, 0, 0), (0, 0, -1), 0),
                    pe_d=(0.10, 0.04 * foot, 0.035 * max(foot, 0), -10, 10), pe_e=(-0.10, -0.04 * foot, 0.035 * max(-foot, 0), 10, 10))

    dazed = pose(raiz=(-0.17, 0, 0, 360, 0, 0), quadril=(0, 0, -0.03), tronco=(0, 9, 4),
                 mao_d=right(0.205, 0.02, 0.29), mao_e=left(0.205, 0.02, 0.29))
    reach = {"raiz": (-0.17, 0, 0, 360, 0, 0), "cotovelo_d": (1, 0.1, 0.1), "cotovelo_e": (1, 0.1, 0.1)}

    def pat(high, d=0.03, both=False, **more):
        other = left(0.03, 0.04, high + 0.02, (-0.6, 0.6, 0.1), (0, -0.2, -1), 0.1) if both else dazed["mao_e"]
        return pose(dazed, **{**reach, "mao_d": right(d, 0.05, high, (-0.8, 0.5, 0.1), (0, -0.2, -1), 0.1), "mao_e": other, **more})

    horror = pose(dazed, raiz=(-0.17, 0, 0.0, 360, 0, 0), quadril=(0, -0.01, -0.06), tronco=(0, -10, 0),
                  mao_d=right(0.27, 0.10, 0.60, (0.5, 0.3, 1), (-0.3, 1, 0), 0), mao_e=left(0.27, 0.10, 0.60, (0.5, 0.3, 1), (-0.3, 1, 0), 0),
                  pe_d=(0.12, 0, 0, -20), pe_e=(-0.12, 0, 0, 20))

    def flail(k):
        high, low = (0.27, 0.02, 0.74), (0.31, 0.10, 0.56)
        a, b = (high, low) if (k // 2) % 2 == 0 else (low, high)
        return pose(mao_d=right(*a, (0.5, 0, 1), (0, 1, 0), 0), mao_e=left(*b, (0.5, 0, 1), (0, 1, 0), 0))

    # Vai para a esquerda da tela, dá a volta pela frente e vem de encontro à própria cabeça.
    def path(t):
        if t < 0.42:
            u = t / 0.42
            return (-0.17 + 0.72 * u, 0.02 + 0.05 * u, 360 - 88 * min(u * 3, 1))
        if t < 0.62:
            u = (t - 0.42) / 0.20
            return (0.55 + 0.09 * math.sin(u * math.pi), 0.07 + 0.22 * u, 272 + 176 * u)
        u = (t - 0.62) / 0.38
        return (0.55 - 0.75 * u, 0.29 - 0.10 * u, 448)

    trip = pose(raiz=(-0.27, 0.19, 0.02, 448, 28, 0), quadril=(0, 0, -0.03), tronco=(0, 22, 0),
                mao_d=right(0.20, 0.22, 0.70, (0, 1, 0.6), (-0.3, 0, -1), 0), mao_e=left(0.22, 0.20, 0.74, (0, 1, 0.8), (-0.3, 0, -1), 0),
                pe_d=(0.06, -0.12, 0.05, 0, 55), pe_e=(-0.06, -0.10, 0.03, 0, 45))
    fly = pose(trip, raiz=(-0.52, 0.18, -0.02, 448, 74, 0), tronco=(0, 2, 0),
               pe_d=(0.10, -0.05, 0.03, 0, 60), pe_e=(-0.10, -0.03, 0.06, 0, 60))
    prone = {"back": False, "f": 0.17, "height": 0.115,
             "mao_d": right(0.23, 0.05, 0.74, (0.3, 0, 1), (0, 1, 0), 0), "mao_e": left(0.25, 0.05, 0.70, (0.4, 0, 1), (0, 1, 0), 0)}
    # As pernas passam do ponto e quase dobram o corpo por cima, como escorpião.
    slam = lying(448, d=-0.70, **prone, tronco=(0, -10, 0), pe_d=(0.09, -0.17, 0.16, 0, 60), pe_e=(-0.09, -0.16, 0.13, 0, 60))
    over = lying(448, d=-0.80, **prone, tronco=(0, -16, 0), bacia=(0, 10, 0), pe_d=(0.10, -0.20, 0.22, 0, 60), pe_e=(-0.08, -0.19, 0.20, 0, 60))
    rest = lying(448, d=-0.86, **prone, pe_d=(0.11, -0.02, 0.0, -20, 60), pe_e=(-0.10, -0.02, 0.0, 20, 60))
    kick = {**rest, "pe_e": (-0.10, -0.12, 0.05, 20, 60)}
    return act(body, bored(22) + startle(hit) + [
        (hit, pose(LAND, tronco=(-20, 16, -14)), "suave"), (hit + 3, flung, "sai"),
        (hit + 7, whirl(-0.17, 120, -14, 1), "linear"), (hit + 11, whirl(-0.20, 235, -6, -1), "linear"),
        (hit + 16, whirl(-0.18, 330, 7, 1), "sai"), (hit + 21, pose(dazed, raiz=(-0.17, 0, 0, 360, 0, -8)), "suave"),
        (hit + 27, pose(dazed, raiz=(-0.17, 0, 0, 360, 0, 5)), "suave"), (hit + 33, dazed, "suave"),
        (82, dazed, "linear"),
        (88, pat(0.68), "sai"), (92, pat(0.60), "entra"), (95, pat(0.67, -0.03), "suave"), (98, pat(0.59, -0.03), "entra"),
        (102, pat(0.66, 0.08, True), "suave"), (105, pat(0.60, 0.06, True), "suave"), (110, pat(0.60, 0.02, True), "linear"),
        (114, horror, "sai"), (119, pose(horror, quadril=(0, 0, -0.085)), "suave"),
    ] + steps(120, 150, 3.75, path, flail) + [
        (153, trip, "linear"), (157, fly, "linear"), (161, slam, "entra"), (165, over, "sai"), (172, rest, "entra"),
        (186, rest, "linear"), (189, kick, "sai"), (193, rest, "entra"), (240, rest, "linear"),
    ])


# --- Esmagado: a sombra cresce, ele olha para cima, tenta correr, desiste ----------------------
def crush(body):
    hit = 50
    looks_down = pose(tronco=(-6, 14, 0), cabeca=(-12, 40, 4), quadril=(0, 0, -0.02),
                      mao_d=right(0.24, 0.05, 0.36, (0.6, 0.5, -0.5), (0, 0, -1), 0.1), mao_e=left(0.24, 0.05, 0.36, (0.6, 0.5, -0.5), (0, 0, -1), 0.1))
    looks_up = pose(tronco=(0, -8, 0), cabeca=(0, -38, 0), quadril=(0, -0.01, -0.02))
    gulp = pose(looks_up, quadril=(0, -0.01, -0.045), cabeca=(0, -42, 0), tronco=(0, -5, 0))
    hop = pose(looks_up, raiz=(0, 0, 0.09, 0, 0, 0), tronco=(0, -10, 0), cabeca=(0, -34, 0),
               mao_d=right(0.30, 0.04, 0.66, (0.6, 0.1, 1), (-0.2, 1, 0), 0), mao_e=left(0.30, 0.04, 0.66, (0.6, 0.1, 1), (-0.2, 1, 0), 0),
               pe_d=(0.13, 0.02, 0.05, -34, 30), pe_e=(-0.13, 0.03, 0.07, 34, 30))
    cower = pose(quadril=(0, -0.02, -0.135), tronco=(0, 30, 0), cabeca=(0, 34, 0),
                 mao_d=right(0.135, 0.09, 0.80, (-0.7, 0.2, 0.6), (-0.6, -0.4, -0.7), 0.1), mao_e=left(0.135, 0.09, 0.80, (-0.7, 0.2, 0.6), (-0.6, -0.4, -0.7), 0.1),
                 pe_d=(0.09, 0.02, 0, -16), pe_e=(-0.09, 0.03, 0, 16), cotovelo_d=(1, 0.5, 0), cotovelo_e=(1, 0.5, 0), duro=1.0)

    def scramble(k):
        swing = 0.12 if (k // 2) % 2 == 0 else -0.06
        return pose(mao_d=right(0.18, swing, 0.42, (0, 1, 0.3), grip=1), mao_e=left(0.18, 0.06 - swing, 0.42, (0, 1, 0.3), grip=1))

    # De costas, em estrela, com a cara para cima. O corpo é achatado no jogo; o braço direito, não:
    # ele sai de baixo da fera, bate no chão pedindo para parar e, no fim, ainda dá tchau.
    def flat_out(lift=0.0, out=0.355):
        return lying(0, back=True, height=0.075, cabeca=(0, -6, 0), duro=1.0, cotovelo_d=(1, 0.5, 0.2),
                     mao_d=right(out, -0.055 + lift, 0.28, (1, 2.2 * lift, -0.8), (0, -1, 0), 0.0),
                     mao_e=left(0.33, -0.03, 0.66, (1, 0, 0.6), (0, 1, 0), 0),
                     pe_d=(0.19, 0.0, 0.03, -55, 20), pe_e=(-0.18, 0.0, 0.03, 55, 20))

    def bye(aside=0.0):
        return {**flat_out(), "mao_d": right(0.26 + aside, 0.20, 0.45, (aside * 6, 1, 0.1), (0, 0.1, -1), 0.0)}

    keys = [
        (0, AWAY, ""), (12, AWAY2, "suave"), (18, looks_down, "suave"), (24, pose(looks_down, cabeca=(14, 42, -4)), "suave"),
        (29, looks_up, "suave"), (33, gulp, "suave"), (37, hop, "sai"),
    ] + steps(39, 44, 2.5, lambda t: (-0.03 * t, 0, 60), scramble, 24) + [
        (hit - 3, cower, "sai"), (hit - 1, pose(cower, quadril=(0, -0.02, -0.15)), "linear"),
        (hit, flat_out(out=0.20), "linear"), (hit + 16, flat_out(out=0.20), "linear"), (hit + 26, flat_out(0.02), "sai"),
    ]
    at = hit + 33
    for _ in range(3):
        keys += [(at, flat_out(0.15), "sai"), (at + 5, flat_out(), "entra"), (at + 8, flat_out(0.015), "sai")]
        at += 14
    keys += [(at + 5, flat_out(0.12), "suave"), (at + 13, flat_out(0.10), "linear"), (at + 17, flat_out(), "entra")]
    keys += [(172, flat_out(), "linear"), (180, bye(), "suave")]
    for k in range(4):
        keys.append((186 + 5 * k, bye(0.05 * (1 if k % 2 == 0 else -1)), "suave"))
    keys += [(207, bye(), "suave"), (213, flat_out(), "entra"), (240, flat_out(), "linear")]
    return act(body, keys)


# --- Furo: dobra com o golpe, acha o buraco, respira aliviado e só então cai -------------------
def hole(body):
    hit, again = 40, 88
    folded = pose(raiz=(-0.10, 0.09, 0.055, -8, 0, 0), quadril=(-0.03, 0.06, -0.01), bacia=(0, -14, -8), tronco=(-10, -30, 14), cabeca=(-14, -30, 16),
                  mao_d=right(0.30, -0.12, 0.52, (1, -0.6, 0.2), (0, 1, 0), 0), mao_e=left(0.29, -0.13, 0.50, (1, -0.6, 0.2), (0, 1, 0), 0),
                  pe_d=(0.11, -0.05, 0.04, -14, 40), pe_e=(-0.09, -0.07, 0.05, 14, 40))
    slides = pose(folded, raiz=(-0.21, 0.13, 0.0, -4, 0, 0), quadril=(-0.01, -0.02, -0.09), bacia=(0, 0, 0), tronco=(-4, 32, 6), cabeca=(-4, 26, 6),
                  mao_d=right(0.27, 0.16, 0.42, (0.8, 0.8, 0), (0, 0, -1), 0), mao_e=left(0.27, 0.16, 0.42, (0.8, 0.8, 0), (0, 0, -1), 0),
                  pe_d=(0.12, 0.07, 0, -14), pe_e=(-0.10, 0.03, 0, 14))
    here = (-0.22, 0.13, 0, 0, 0, 0)
    up = pose(raiz=here, quadril=(0, 0, -0.03), tronco=(0, 2, -3), cabeca=(-6, 2, 4))
    finds = pose(raiz=here, quadril=(0, -0.02, -0.035), tronco=(0, 20, 0), cabeca=(0, 44, 0),
                 mao_d=right(0.20, 0.17, 0.42, (-0.3, 1, 0.1), (-0.5, 0, -1), 0.0), mao_e=left(0.20, 0.17, 0.42, (-0.3, 1, 0.1), (-0.5, 0, -1), 0.0))
    peers = pose(finds, tronco=(6, 25, 5), cabeca=(6, 48, 10), quadril=(0.01, -0.03, -0.045))
    zip_by = pose(raiz=(-0.22, 0.13, 0.012, 0, 0, 0), tronco=(0, -4, 0), cabeca=(0, -6, 0), quadril=(0, 0, -0.005),
                  mao_d=right(0.27, 0.07, 0.52, (0.8, 0.4, 0.8), (0, 0.6, -1), 0), mao_e=left(0.27, 0.07, 0.52, (0.8, 0.4, 0.8), (0, 0.6, -1), 0))
    behind = pose(raiz=here, bacia=(14, 0, 0), tronco=(34, 2, -3), cabeca=(86, 4, 0), quadril=(0.01, 0, -0.02))
    wipe = pose(raiz=here, tronco=(-6, -6, 2), cabeca=(0, -8, 6), quadril=(0, 0, -0.012),
                mao_d=right(-0.055, 0.215, 0.755, (-1, 0.1, 0.2), (0, -1, 0), 0.1), cotovelo_d=(1, 0.3, 0.2))
    wiped = pose(wipe, tronco=(8, 4, -2), cabeca=(4, 8, -4), quadril=(0, 0, -0.03),
                 mao_d=right(0.24, 0.17, 0.62, (0.4, 0.8, 0.3), (0, -0.4, -1), 0.0))
    ok = pose(raiz=here, cabeca=(0, 2, 8), tronco=(-6, 0, 2),
              mao_d=right(0.17, 0.215, 0.56, (-0.5, 0.8, 0.3), (-0.9, -0.5, 0), 1.0))
    sway = pose(raiz=(-0.22, 0.13, 0, 0, 0, 7), tronco=(0, 6, 8), cabeca=(0, 14, 20), quadril=(0.02, 0, -0.03))
    knees = pose(raiz=here, quadril=(0, 0.01, -0.182), tronco=(0, 6, -4), cabeca=(0, 24, -10),
                 mao_d=right(0.20, 0.03, 0.29), mao_e=left(0.20, 0.03, 0.29),
                 pe_d=(0.09, -0.15, 0.0, -6, 70), pe_e=(-0.09, -0.15, 0.0, 6, 70), duro=1.0)
    tip = pose(knees, raiz=(-0.27, 0.15, -0.02, 72, 38, 0), tronco=(0, 0, 0))
    down = lying(72, back=False, d=-0.36, f=0.18, height=0.125, cabeca=(60, 4, 0), duro=1.0,
                 mao_d=right(0.21, 0.04, 0.30, (0.3, 0, -1), (0, -1, 0), 0.3), mao_e=left(0.28, 0.03, 0.68, (0.6, 0, 1), (0, 1, 0), 0.2),
                 pe_d=(0.10, -0.02, 0.0, -20, 60), pe_e=(-0.11, -0.08, 0.05, 20, 60))
    rest = {**down, "pe_e": (-0.11, -0.02, 0.0, 20, 60)}
    return act(body, bored(16) + startle(hit) + [
        (hit, pose(LAND, duro=1.0), "suave"), (hit + 4, folded, "sai"), (hit + 11, slides, "entra"), (hit + 17, pose(slides, quadril=(-0.02, -0.02, -0.06)), "suave"),
        (hit + 23, up, "suave"), (67, up, "linear"), (74, finds, "suave"), (80, peers, "suave"), (again - 1, peers, "linear"),
        (again + 3, zip_by, "sai"), (again + 9, behind, "suave"), (again + 17, pose(behind, cabeca=(92, 2, 0)), "linear"),
        (110, up, "suave"), (115, wipe, "suave"), (122, wiped, "suave"), (128, ok, "suave"), (138, pose(ok, cabeca=(0, 4, 12)), "linear"),
        (146, sway, "suave"), (152, knees, "entra"), (157, pose(knees, tronco=(0, 14, 5)), "suave"),
        (164, tip, "entra"), (169, down, "entra"), (176, rest, "suave"), (240, rest, "linear"),
    ])


# --- Engolido: vira devagar, olha para cima, treme. Depois, só as pernas ------------------------
def swallow(body):
    turns = pose(raiz=(0, 0, 0, -30, 0, 0), tronco=(-18, 2, 0), cabeca=(-74, 0, 0), quadril=(0, 0, -0.02))
    looks = pose(turns, tronco=(-14, -10, 0), cabeca=(-74, -30, 0), quadril=(-0.01, -0.02, -0.03),
                 mao_d=right(0.17, 0.12, 0.44, (-0.2, 1, 0.8), (-0.4, 0.8, 0), 0.1), mao_e=left(0.12, 0.16, 0.44, (-0.2, 1, 0.8), (-0.4, 0.8, 0), 0.1))
    knock = [pose(looks, quadril=(0.012 * s, -0.02, -0.055), pe_d=(0.07 + 0.012 * s, 0.0, 0, 8), pe_e=(-0.07 + 0.012 * s, 0.01, 0, -8)) for s in (1, -1)]
    small = pose(looks, quadril=(-0.02, -0.03, -0.14), tronco=(-20, 22, -8), cabeca=(-60, 20, -8),
                 mao_d=right(0.13, 0.13, 0.78, (-0.5, 0.2, 0.8), (0.8, 0.4, 0), 0.0), mao_e=left(0.10, 0.17, 0.74, (-0.6, 0.2, 0.8), (0.4, 0.8, 0), 0.0), cotovelo_d=(1, 0.5, 0))

    def bike(k, force):
        s = 1 if k % 2 == 0 else -1
        a, b = (0.12 * force, 0.10 * force), (-0.15 * force, 0.02)
        r, l = (a, b) if s > 0 else (b, a)
        return pose(quadril=(0, 0, 0), bacia=(8 * s * force, 0, 7 * s * force),
                    pe_d=(0.10, r[0], r[1], -14, 45 if r[0] < 0 else -10), pe_e=(-0.10, l[0], l[1], 14, 45 if l[0] < 0 else -10))

    kicks = [(50 + 5 * k, bike(k, 1.0), "suave") for k in range(9)]
    kicks += [(95 + 8 * k, bike(k, 0.55 - 0.18 * k), "suave") for k in range(3)]
    limp = pose(quadril=(0, 0, 0), pe_d=(0.09, -0.02, 0, -20, 50), pe_e=(-0.09, -0.03, 0, 20, 50))
    return act(body, [(0, AWAY, ""), (14, AWAY2, "suave"), (24, AWAY2, "linear"), (31, turns, "suave"), (37, looks, "suave"),
                      (39, knock[0], "suave"), (41, knock[1], "linear"), (43, knock[0], "linear"), (45, small, "sai"), (48, small, "linear")]
               + kicks + [(122, limp, "suave"), (240, limp, "linear")])


# --- Choque: em X, tremendo no ar; cai duro, tostado, e olha a própria mão -----------------------
def shock(body):
    def star(s, high):
        return pose(raiz=(0.008 * s, 0, high, 0, 0, 5 * s), quadril=(0, 0, 0), tronco=(0, -12 + 5 * s, 6 * s), cabeca=(10 * s, -16, -8 * s),
                    mao_d=right(0.345, 0.0, 0.60 + 0.05 * s, (1, 0, 0.5), (0, 1, 0), 0), mao_e=left(0.345, 0.0, 0.60 - 0.05 * s, (1, 0, 0.5), (0, 1, 0), 0),
                    pe_d=(0.17, 0.02, 0.02 + 0.02 * s, -40, 25), pe_e=(-0.17, 0.02, 0.02 - 0.02 * s, 40, 25), duro=1.0)

    feels = pose(tronco=(0, -3, 0), cabeca=(-20, 0, 0), mao_d=right(0.25, 0.05, 0.40, (0.6, 0.3, -0.6), (0, 0, -1), 0), mao_e=left(0.25, 0.05, 0.40, (0.6, 0.3, -0.6), (0, 0, -1), 0))
    shaking = []
    for k in range(17):
        rise = 0.13 * min(1, k / 4)
        shaking.append((30 + 4 * k if k else 32, star(1 if k % 2 == 0 else -1, rise), "suave"))
    stiff = pose(quadril=(0, 0, -0.05), tronco=(0, 0, 0), cabeca=(0, 0, 0), duro=1.0,
                 mao_d=right(0.30, 0.02, 0.50, (1, 0, 0), (0, 0, -1), 0), mao_e=left(0.30, 0.02, 0.50, (1, 0, 0), (0, 0, -1), 0),
                 pe_d=(0.14, 0.01, 0, -34), pe_e=(-0.14, 0.01, 0, 34))
    straight = pose(stiff, quadril=(0, 0, -0.012), duro=0.0)
    hand = pose(straight, cabeca=(-24, 14, 6), tronco=(-6, 4, 0), mao_d=right(0.15, 0.225, 0.56, (-0.1, 0.4, 1), (0, -1, 0.3), 0.0))
    turned = pose(hand, mao_d=right(0.15, 0.225, 0.56, (0.1, 0.4, 1), (0, 1, 0.3), 0.0))
    camera = pose(hand, cabeca=(0, 2, 14), tronco=(0, 2, 0))
    return act(body, [(0, AWAY, ""), (12, feels, "suave"), (22, pose(feels, cabeca=(24, -6, 0)), "suave"), (29, pose(feels, quadril=(0, 0, -0.03)), "suave")]
               + shaking + [(97, star(1, 0.13), "linear"), (101, stiff, "entra"), (106, straight, "sai"), (124, straight, "linear"),
                            (131, hand, "suave"), (135, turned, "suave"), (139, hand, "suave"), (143, camera, "suave"), (240, camera, "linear")])


# --- Fogo amigo: positivo para a câmera, leva o tiro, acusa o colega e cai apontando -------------
def betrayed(body):
    hit = 40
    thumb = pose(raiz=(0, 0, 0, 6, 0, 0), tronco=(-10, -2, 3), cabeca=(-6, -2, 7), quadril=(-0.015, 0, -0.014),
                 mao_d=right(0.165, 0.225, 0.565, (-0.5, 0.8, 0.3), (-0.9, -0.5, 0), 1.0))
    pump = pose(thumb, mao_d=right(0.16, 0.235, 0.61, (-0.5, 0.8, 0.4), (-0.9, -0.5, 0), 1.0), cabeca=(-6, 4, 9), quadril=(-0.015, 0, -0.03))
    hears = pose(thumb, cabeca=(-58, -2, 0), tronco=(-14, 0, 0))
    arch = pose(raiz=(-0.09, 0.02, 0.05, -10, 0, 0), quadril=(-0.03, 0.05, 0.0), bacia=(0, -8, -8), tronco=(-10, -30, -10), cabeca=(-16, -28, 0),
                mao_d=right(0.32, -0.08, 0.56, (1, -0.4, 0.4), (0, 1, 0), 0), mao_e=left(0.30, -0.10, 0.52, (1, -0.4, 0.2), (0, 1, 0), 0),
                pe_d=(0.12, -0.04, 0.03, -14, 30), pe_e=(-0.07, -0.02, 0.02, 14, 25))
    here = (-0.17, 0, 0, 0, 0, 0)
    stoop = pose(raiz=here, quadril=(0, -0.02, -0.06), tronco=(0, 24, 0), cabeca=(0, 30, 0),
                 mao_d=right(0.09, 0.17, 0.48, (-1, 0.3, 0), (0, -1, 0), 0.1), mao_e=left(0.18, 0.12, 0.40, (0, 1, 0), grip=0.2))
    sees = pose(stoop, tronco=(-8, 12, 0), cabeca=(-72, 6, 0), quadril=(0, -0.01, -0.04))
    point = pose(raiz=(-0.17, 0, 0, -62, 0, 0), quadril=(0, 0, -0.02), tronco=(18, -4, 0), cabeca=(-6, -4, 0),
                 mao_d=right(0.105, 0.265, 0.575, (0, 1, 0.05), (-1, 0, 0), 0.0), mao_e=left(0.10, 0.15, 0.46, (-1, 0.3, 0), (0, -1, 0), 0.1))
    you = [pose(point, mao_d=right(0.105, 0.265, 0.575 + 0.02 * s, (0, 1, 0.05), (-1, 0, 0), 0.0), cabeca=(-6, -4 + 2 * s, 0), duro=1.0) for s in (1, -1)]
    lean = pose(you[0], raiz=(-0.18, 0, 0.0, -66, -14, 0), pe_d=(0.085, 0.03, 0.0, -14, -10), pe_e=(-0.085, 0.05, 0, 14, -10))
    aim = {"mao_d": right(0.10, 0.27, 0.56, (0, 1, 0), (-1, 0, 0), 0.0), "mao_e": left(0.29, -0.03, 0.46, (1, 0, -0.4), (0, 1, 0), 0.2)}
    fallen = lying(-72, d=-0.36, height=0.115, cabeca=(0, -4, 0), duro=1.0, **aim, pe_d=(0.10, 0.04, 0.03, -20, -10), pe_e=(-0.10, 0.03, 0.02, 20, -10))
    bump = {**fallen, "raiz": (-0.37, 0, 0.135 - HIP, -72, -84, 0)}
    dead = {**fallen, "mao_d": right(0.30, -0.02, 0.50, (1, 0, 0), (0, 1, 0), 0.2), "pe_d": (0.10, 0.0, 0.0, -26, 20), "pe_e": (-0.10, 0.0, 0.0, 26, 20)}
    trembling = [(84 + 3 * k, you[k % 2], "suave") for k in range(6)]
    return act(body, [(0, thumb, ""), (9, pump, "suave"), (14, thumb, "suave"), (20, pump, "suave"), (25, thumb, "suave"), (30, hears, "sai"), (39, hears, "linear"),
                      (hit, hears, "linear"), (hit + 4, arch, "sai"), (hit + 13, stoop, "suave"), (66, stoop, "linear"), (72, sees, "suave"), (76, sees, "linear"),
                      (82, point, "sai")] + trembling
               + [(104, lean, "suave"), (113, fallen, "entra"), (117, bump, "sai"), (121, fallen, "entra"), (140, fallen, "linear"), (147, dead, "entra"), (240, dead, "linear")])


# --- O colega: mira, atira, entende o que fez, disfarça e sai de fininho -------------------------
def culprit(body):
    aim = {**BASE, **chibi.AIM}
    breathe = {**BASE, **chibi.AIM_BREATH}
    kick = {**BASE, **chibi.KICK}
    lowers = pose(tronco=(0, 8, 0), cabeca=(0, 6, 0), quadril=(0, -0.01, -0.03), mundo=1.0,
                  mao_d=right(0.10, 0.17, 0.36, (-0.2, 1, -0.5), grip=0.9), mao_e=left(0.14, 0.15, 0.36, (-0.2, 1, -0.3), grip=0.4))
    oops = pose(tronco=(0, -8, 0), cabeca=(0, -4, 0), quadril=(0, -0.02, -0.045), mundo=0.0,
                mao_d=right(0.21, 0.13, 0.62, (0.1, 0.2, 1), (-0.2, 1, 0), 0.7), mao_e=left(0.21, 0.13, 0.62, (0.1, 0.2, 1), (-0.2, 1, 0), 0.0))
    shrug = pose(tronco=(-18, 0, 4), cabeca=(-64, 2, 16), quadril=(0, 0, -0.02),
                 mao_d=right(0.27, 0.14, 0.46, (0.8, 0.7, 0.2), (0, 0, 1), 0.3), mao_e=left(0.27, 0.14, 0.46, (0.8, 0.7, 0.2), (0, 0, 1), 0.0))
    hides = pose(tronco=(10, -3, -3), cabeca=(-50, -10, 0), quadril=(0, 0, -0.012), mao_d=right(0.10, -0.15, 0.34, (-1, -0.2, 0), (0, -1, 0), 0.9),
                 mao_e=left(0.09, -0.15, 0.36, (-1, -0.2, 0), (0, -1, 0), 0.4), cotovelo_d=(1, -0.6, 0), cotovelo_e=(1, -0.6, 0))
    whistle = pose(hides, cabeca=(40, -16, 0), tronco=(-8, -5, 3))
    creep = pose(tronco=(0, 22, 0), quadril=(0, 0.02, -0.075), mao_d=right(0.10, 0.17, 0.52, (0, 0.5, -1), (-0.2, 1, 0), 0.3),
                 mao_e=left(0.10, 0.17, 0.52, (0, 0.5, -1), (-0.2, 1, 0), 0.3), cotovelo_d=(1, -0.2, 0.2), cotovelo_e=(1, -0.2, 0.2))
    keys = [(0, aim, ""), (18, breathe, "suave"), (35, aim, "suave"), (39, aim, "linear"), (41, kick, "sai"), (49, breathe, "suave"), (54, aim, "suave"),
            (62, lowers, "suave"), (68, lowers, "linear"), (74, oops, "sai"), (88, pose(oops, cabeca=(6, -2, 0)), "linear"),
            (95, shrug, "sai"), (106, pose(shrug, cabeca=(-64, 0, 19)), "linear"), (114, hides, "suave"), (122, whistle, "suave"), (130, hides, "suave")]
    # Vira de costas e anda na ponta do pé: sobe o joelho, para no ar, pousa.
    at, d = 137, 0.0
    keys.append((at, pose(creep, raiz=(0, 0, 0, 178, 0, 0)), "suave"))
    for k in range(6):
        s = 1 if k % 2 == 0 else -1
        high, plant = (0.05, 0.13, 0, -10), (-0.06, 0.0, 0, 30)
        lift = {("pe_d" if s > 0 else "pe_e"): (0.07 * s, *high), ("pe_e" if s > 0 else "pe_d"): (-0.07 * s, *plant)}
        reach = {("pe_d" if s > 0 else "pe_e"): (0.07 * s, 0.11, 0.0, 0, -12), ("pe_e" if s > 0 else "pe_d"): (-0.07 * s, -0.11, 0.02, 0, 45)}
        glance = -60 if k == 2 else 0
        keys.append((at + 6, pose(creep, raiz=(0, -d - 0.06, 0.03, 180, 0, 0), quadril=(-0.02 * s, 0.0, -0.03), cabeca=(glance, 4, 4 * s), **lift), "sai"))
        keys.append((at + 9, pose(creep, raiz=(0, -d - 0.08, 0.03, 180, 0, 0), quadril=(-0.02 * s, 0.0, -0.03), cabeca=(glance, 4, 4 * s), **lift), "linear"))
        d += 0.19
        keys.append((at + 14, pose(creep, raiz=(0, -d, 0.0, 180, 0, 0), quadril=(0, 0.0, -0.085), cabeca=(glance, 8, 0), **reach), "entra"))
        at += 14
    keys.append((240, keys[-1][1], "linear"))
    return act(body, keys)


# --- Do número para o osso ------------------------------------------------------------------------
def flat(value):
    return [value] if isinstance(value, (int, float)) else [x for part in value for x in flat(part)]


def shaped(like, numbers):
    if isinstance(like, (int, float)):
        return numbers.pop(0)
    return tuple(shaped(part, numbers) for part in like)


def full(p):
    feet = {k: tuple(p[k]) + (0.0,) * (5 - len(p[k])) for k in ("pe_d", "pe_e")}
    return {**p, **feet}


def act(body, keys):
    """Interpola, solta as pontas e monta os ossos. `duro` = 1 tira a sobra (tranco, choque)."""
    keys = [(at, full(p), ease) for at, p, ease in keys]
    for a, b in zip(keys, keys[1:]):
        assert b[0] > a[0], f"chaves fora de ordem: {a[0]} e {b[0]}"
    plain = []
    for frame in range(keys[-1][0] + 1):
        after = next(i for i, k in enumerate(keys) if k[0] >= frame)
        if keys[after][0] == frame:
            plain.append(dict(keys[after][1]))
            continue
        a, b = keys[after - 1], keys[after]
        t = chibi.EASE[b[2]]((frame - a[0]) / (b[0] - a[0]))
        plain.append({k: chibi.mix(a[1][k], b[1][k], t) for k in BASE})
    state = {k: (flat(plain[0][k]), [0.0] * len(flat(plain[0][k]))) for k in LAG}
    poses, worst = [], 0.0
    for p in plain:
        soft = dict(p)
        for key, (pull, brake) in LAG.items():
            goal, (now, speed) = flat(p[key]), state[key]
            for i, target in enumerate(goal):
                speed[i] = (speed[i] + (target - now[i]) * pull) * brake
                now[i] += speed[i]
                if p["duro"] > 0:
                    now[i] += (target - now[i]) * p["duro"]
            soft[key] = shaped(p[key], list(now))
            if key.startswith("mao"):
                soft[key] = (*soft[key][:3], min(max(soft[key][3], 0.0), 1.0))
        worst = max(worst, chibi.apply(body, soft))
        d, f, c, giro, inclina, tomba = p["raiz"]
        hip = body.at("Hip")
        spin = chibi.turn(giro, inclina, tomba).to_matrix().to_4x4()
        middle = Matrix.Translation(hip.translation)
        body.put("Hip", Matrix.Translation(chibi.world(d, f, c)) @ middle @ spin @ middle.inverted() @ hip)
        poses.append(chibi.snapshot(body))
    print(f"  maior erro de alcance do pé: {worst:.3f}")
    return poses


MADE = {"bite": bite, "crush": crush, "hole": hole, "swallow": swallow, "shock": shock,
        "betrayed": betrayed, "culprit": culprit}

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = chibi.FPS
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "agents", "agent_1", "agent_1.glb"), disable_bone_shape=True)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    rig.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for thing in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(thing)
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix()
    skeleton = chibi.Body(rig)
    for name, make in MADE.items():
        chibi.write(rig, name, make(skeleton))
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix()
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(ROOT, "ui", "kill_cam", "acting.glb"), export_format="GLB",
        export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=True,
    )
    print("OK", os.path.getsize(os.path.join(ROOT, "ui", "kill_cam", "acting.glb")))
