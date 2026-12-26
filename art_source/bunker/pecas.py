"""Peças das salas da missão: kit de fábrica do Kenney (CC0) mais aço, lona e vidro feitos aqui.
Uma por objeto do desenho, já juntas numa malha só, em levels/bunker/pieces/.

    blender -b --factory-startup --python art_source/bunker/pecas.py [-- nome nome]
    (importar no Godot) e depois: python art_source/bunker/materiais.py pecas

Medidas do jogo: x comprimento, y altura, z frente. A colisão não sai daqui: ela é a do desenho da
sala, com 1,1 m de altura, por isso nada que segura tiro fica com menos de 1 m.
"""

import bmesh
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montar import *  # noqa: E402,F403

random.seed(9)

# ---------- Depósito ----------

def belt(boxes):
    kit("conveyor-long-stripe-sides", (-0.48, 0, 0), 0, (1.0, 1.9, 0.86))
    kit("conveyor-stripe-sides", (1.0, 0, 0), 0, (0.98, 1.9, 0.86))
    for x in (-1.3, -0.45, 0.4, 1.3):
        bx((0.08, 0.3, 0.8), (x, 0.15, 0), "aco_fundo", 0)
    for name, x, yaw, size in boxes:
        kit(name, (x, 0.76, 0), yaw, size, "peca_caixa")


belt([("box-small", -1.0, 6, (1.0, 0.9, 1.0)), ("box-wide", -0.2, -5, (0.8, 0.75, 0.7))])
kit("robot-arm-a", (1.0, 0.0, 0), 0, (0.95, 0.62, 0.95),
    joints={"element-b": -18, "element-d": 62, "element-f": 58})
done("esteira_braco")

belt([("box-wide", -0.95, 4, (0.95, 0.85, 0.74)), ("box-small", 0.02, -8, (0.95, 0.75, 1.0)),
      ("box-wide", 0.95, 2, (0.8, 0.95, 0.74))])
done("esteira_caixas")

for x in (-1.42, 0.0, 1.42):
    for z in (-0.38, 0.38):
        bx((0.07, 1.5, 0.07), (x, 0.75, z), "aco_sala", 0)
    bx((0.05, 0.06, 0.72), (x, 1.44, 0), "aco_sala", 0)
for y in (0.14, 0.78):
    bx((2.9, 0.06, 0.84), (0, y, 0), "aco_sala", 0.008)
for x in (-0.71, 0.71):
    for way in (1, -1):
        tube((x - 0.68 * way, 0.2, -0.38), (x + 0.68 * way, 1.4, -0.38), 0.014, "aco_sala", 5)
names = ["box-small", "box-large", "box-small", "box-wide", "box-small", "box-large"]
for j in range(6):
    spot = (-1.02 + (j % 3) * 1.02, 0.17 if j < 3 else 0.81, 0)
    kit(names[j], spot, (j * 37) % 14 - 7, (0.66, 0.8, 0.68), "peca_caixa")
done("estante")


def pallet(width):
    for z in (-0.38, 0, 0.38):
        bx((width, 0.07, 0.1), (0, 0.035, z), "aco_fundo", 0)
    bx((width, 0.05, 0.9), (0, 0.095, 0), "aco_sala", 0.006)


pallet(2.84)
kit("box-large", (-0.85, 0.12, 0), 3, (0.9, 1.15, 0.86), "peca_caixa")
kit("box-wide", (0.62, 0.12, 0), -2, (0.86, 1.2, 0.8), "peca_caixa")
kit("box-small", (-0.6, 0.75, 0), 18, (0.8, 0.7, 0.8), "peca_caixa")
kit("box-small", (0.62, 0.78, 0), -9, (0.8, 0.62, 0.9), "peca_caixa")
done("palete")

for z in (-0.25, 0.25):
    kit("pipe-large-long", (-0.45, 0.02, z), 0, (0.98, 0.5, 0.48), "peca_cano")
kit("pipe-large-long", (-0.45, 0.46, 0), 0, (0.98, 0.56, 0.5), "peca_cano")
kit("pipe-large-valve", (1.0, 0, 0), 90, (0.86, 1.0, 0.86))
for x in (-1.2, 0.3):
    bx((0.06, 0.5, 0.94), (x, 0.25, 0), "aco_fundo", 0)
done("canos_pilha")

pallet(1.86)
kit("box-large", (-0.38, 0.12, 0), 2, (0.92, 1.15, 0.84), "peca_caixa")
kit("box-small", (0.58, 0.12, 0.02), -6, (1.05, 1.05, 1.4), "peca_caixa")
kit("box-wide", (-0.2, 0.75, 0), 12, (0.8, 0.72, 0.72), "peca_caixa")
done("caixas_2")

# ---------- Máquinas ----------


def slab():
    bx((2.0, 0.1, 2.0), (0, 0.05, 0), "aco_sala", 0.02)
    for x in (-0.9, 0.9):
        for z in (-0.9, 0.9):
            turned([(0.05, 0.0), (0.04, 0.03)], (x, 0.1, z), "aco_fundo", 6)


slab()
kit("machine-connection-hole", (-0.48, 0, 0), 0, (0.80, 0.86, 1.2))
kit("machine-window", (0.48, 0, 0), 0, (0.80, 0.86, 1.2))
kit("hopper-high-round", (-0.48, 1.0, 0), 0, (1.15, 0.95, 1.15))
kit("pipe-large-bend", (0.5, 0.98, -0.3), 180, 0.5, "peca_cano")
done("funil")

slab()
for z in (-0.47, 0.47):
    kit("pipe-large-long", (0, 0, z), 0, (0.94, 0.98, 0.94), "peca_cano")
kit("pipe-large-valve", (0, 0.02, 0.55), 0, (0.8, 0.94, 0.94))
kit("piston-thin-round", (-0.55, 0.86, -0.4), 0, (0.7, 0.55, 0.7))
turned([(0.13, 0.0), (0.13, 0.05), (0.1, 0.07)], (0.55, 1.0, -0.42), "aco_claro", 14)
done("caldeira")

slab()
kit("machine-window-bar", (-0.48, 0, 0), 0, (0.80, 0.86, 1.2))
kit("machine-connection-pipe", (0.48, 0, 0), 0, (0.80, 0.78, 1.2))
done("prensa")

slab()
for x in (-0.47, 0.47):
    for z in (-0.47, 0.47):
        kit("piston-round", (x, 0, z), 0, (0.92, 1.06 if x * z > 0 else 0.98, 0.92))
done("bombas")

slab()
kit("machine-fortified", (0, 0, -0.12), 90, (1.05, 0.84, 1.15))
kit("cog-a", (0.5, 0.62, 0.62), 0, (0.62, 0.5, 0.62), "peca_cano")
kit("lever-single", (-0.62, 0.1, 0.72), 0, 0.9)
turned([(0.09, -0.86), (0.09, 0.86)], (0, 0.62, 0.62), "aco_claro", 10, "x")
done("torno")

slab()
for x in (-0.8, 0.8):
    for z in (-0.7, 0.7):
        bx((0.1, 0.72, 0.1), (x, 0.44, z), "aco_fundo", 0)
bx((1.84, 0.1, 1.6), (0, 0.82, 0), "aco_sala", 0.02)
bx((1.7, 0.34, 0.06), (0, 0.5, 0.68), "aco_fundo", 0.01)
kit("robot-arm-b", (0.5, 0.86, -0.35), -35, (0.8, 0.42, 0.8),
    joints={"element-b": -30, "element-d": 80, "element-f": 50})
kit("pipe-large-curve", (-0.42, 0.86, 0.1), 30, 0.42, "peca_cano")
bx((0.5, 0.2, 0.3), (0.5, 0.97, 0.5), "chapa", 0.02)
done("solda")

slab()
kit("crane", (-0.3, 0.1, -0.12), 0, (0.48, 0.5, 0.34))
bx((1.0, 0.5, 0.8), (0.4, 0.35, 0.5), "chapa", 0.03)
kit("cog-c", (-0.5, 0.2, 0.55), 0, 0.8, "peca_cano")
kit("piston-square", (0.45, 0.1, -0.5), 0, (0.8, 0.95, 0.75))
done("talha")

# ---------- Oficina e entrada ----------

for x in (-0.8, 0.8):
    bx((0.09, 0.82, 0.7), (x, 0.41, 0.02), "aco_fundo", 0.01)
bx((1.86, 0.08, 0.86), (0, 0.86, 0), "aco_sala", 0.015)
bx((1.6, 0.05, 0.6), (0, 0.28, 0), "aco_fundo", 0.006)
bx((1.8, 0.56, 0.05), (0, 1.16, -0.4), "aco_fundo", 0.008)
for i, x in enumerate((-0.72, -0.48, -0.26, 0.0, 0.26, 0.5, 0.74)):
    tube((x, 1.02, -0.36), (x, 1.24 + 0.06 * (i % 3), -0.36), 0.016 + 0.006 * (i % 2), "aco_claro", 6)
    bx((0.09, 0.05, 0.03), (x, 1.27 + 0.06 * (i % 3), -0.36), "aco_claro", 0.006)
bx((0.26, 0.2, 0.2), (-0.62, 1.0, 0.2), "ferro", 0.03)
turned([(0.02, -0.2), (0.02, 0.2)], (-0.62, 1.02, 0.36), "aco_claro", 8, "z")
bx((0.5, 0.24, 0.28), (0.52, 1.02, 0.08), "chapa", 0.02)
rod(p3([(0.34, 1.16, 0.08), (0.38, 1.24, 0.08), (0.66, 1.24, 0.08), (0.7, 1.16, 0.08)]), 0.014, "ferro", 6)
kit("box-small", (0.35, 0.3, 0.05), 5, (0.9, 0.7, 0.9), "peca_caixa")
kit("cog-b", (0.02, 0.94, 0.12), 0, (0.34, 0.4, 0.34), "peca_cano")
done("bancada_oficina")

for i, (x, y, w, h) in enumerate(((-0.46, 0.0, 0.88, 0.52), (0.48, 0.0, 0.88, 0.52), (-0.1, 0.54, 0.96, 0.5))):
    bx((w, h, 0.74), (x, y + h / 2 + 0.02, 0), "chapa", 0.03)
    for side in (-1, 1):
        bx((0.05, h - 0.04, 0.78), (x + side * w * 0.32, y + h / 2 + 0.02, 0), "ferro", 0.008)
    bx((0.12, 0.07, 0.03), (x, y + h * 0.62, 0.385), "aco_claro", 0.008)
    bx((0.26, 0.12, 0.01), (x + 0.02, y + h * 0.3, 0.374), "tinta_branca", 0)
bx((0.42, 0.22, 0.34), (0.62, 0.67, 0.05), "chapa", 0.02, 12)
done("equipamento_2")

pallet(1.86)
for i, x in enumerate((-0.61, 0.0, 0.61)):
    r, h = 0.29, 0.94 - 0.03 * (i % 2)
    turned([(r, 0), (r, h * 0.3), (r + 0.018, h * 0.32), (r, h * 0.34), (r, h * 0.64), (r + 0.018, h * 0.66),
            (r, h * 0.68), (r, h - 0.02), (r - 0.02, h), (r - 0.03, h - 0.03)], (x, 0.12, 0.04 * (i - 1)),
           ("chapa", "aco_sala", "chapa")[i], 18)
    turned([(0.045, 0), (0.045, 0.03)], (x + 0.12, 0.09 + h, 0.08), "ferro", 8)
done("tambores_2")

r, h = 0.33, 1.02
turned([(r, 0), (r, h * 0.3), (r + 0.02, h * 0.32), (r, h * 0.34), (r, h * 0.64), (r + 0.02, h * 0.66),
        (r, h * 0.68), (r, h - 0.02), (r - 0.02, h), (r - 0.03, h - 0.03)], (-0.06, 0, -0.04), "chapa", 18)
turned([(0.12, 0), (0.12, 0.52), (0.1, 0.6), (0.04, 0.64), (0.04, 0.7)], (0.3, 0, 0.3), "aco_claro", 12)
done("tambor_1")

kit("box-large", (0, 0, 0), 4, (0.74, 1.1, 0.8), "peca_caixa")
kit("box-small", (-0.04, 0.6, 0), -14, (1.0, 0.85, 1.05), "peca_caixa")
done("caixa_1")

# ---------- Painéis e triagem ----------

bx((0.92, 0.72, 0.6), (0, 0.36, -0.04), "aco_sala", 0.02)
bx((0.8, 0.5, 0.02), (0, 0.36, 0.265), "aco_fundo", 0.01)
bx((0.94, 0.05, 0.42), (0, 0.78, 0.12), "aco_claro", 0.012, 0, 14)
for i in range(9):
    bx((0.05, 0.03, 0.05), (-0.32 + 0.08 * i, 0.815, 0.12 + 0.07 * (i % 2)), ("ferro", "tinta_branca")[i % 3 == 0], 0.006)
bx((0.92, 0.5, 0.12), (0, 1.04, -0.24), "aco_sala", 0.02)
bx((0.5, 0.34, 0.02), (-0.16, 1.06, -0.175), "tela_sala", 0)
for i in range(4):
    bx((0.2, 0.05, 0.02), (0.29, 0.94 + 0.08 * i, -0.175), ("ferro", "tela_sala")[i == 2], 0.004)
done("mesa_controle")

bx((0.88, 0.12, 0.88), (0, 0.06, 0), "aco_fundo", 0.02)
bx((0.72, 0.86, 0.6), (0, 0.5, -0.04), "aco_sala", 0.03)
bx((0.74, 0.04, 0.5), (0, 0.97, 0.05), "aco_claro", 0.01, 0, 20)
bx((0.08, 0.3, 0.08), (0, 1.1, -0.18), "aco_fundo", 0)
bx((0.66, 0.4, 0.08), (0, 1.3, -0.16), "aco_sala", 0.02)
bx((0.56, 0.3, 0.02), (0, 1.3, -0.112), "tela_sala", 0)
bx((0.5, 0.3, 0.02), (0, 0.55, 0.27), "persiana_sala", 0)
done("posto_1")

# ---------- Laboratório ----------


def bench():
    bx((2.88, 0.1, 0.72), (0, 0.05, -0.02), "aco_fundo", 0)
    for x in (-0.96, 0.0, 0.96):
        bx((0.93, 0.68, 0.76), (x, 0.44, -0.02), "aco_claro", 0.015)
        bx((0.8, 0.02, 0.02), (x, 0.7, 0.375), "ferro", 0)
    bx((2.96, 0.06, 0.9), (0, 0.82, 0), "tampo_sala", 0.012)


bench()
bx((2.7, 0.05, 0.05), (0, 1.36, -0.28), "aco_claro", 0)
for x in (-1.32, 0.0, 1.32):
    bx((0.05, 0.54, 0.05), (x, 1.11, -0.28), "aco_claro", 0)
for i, x in enumerate((-1.08, -0.72, -0.36, 0.34, 0.72, 1.08)):
    wide = 0.11 if i % 2 else 0.14
    turned([(wide, 0), (wide, 0.36)], (x, 0.87, -0.12), "vidro_sala", 14)
    fill = 0.12 + 0.05 * (i * 5 % 4)
    turned([(wide - 0.015, 0), (wide - 0.015, fill)], (x, 0.88, -0.12), ("frasco_verde", "frasco_ambar")[i % 3 == 1], 14)
    turned([(wide + 0.02, 0), (wide + 0.02, 0.04), (0.05, 0.07)], (x, 1.22, -0.12), "aco_claro", 14)
    bend(p3([(x, 1.28, -0.12), (x, 1.36, -0.12), (x + 0.18, 1.36, -0.12)]), 0.014, "aco_claro", 0.05, 6)
bx((0.34, 0.03, 0.26), (0.0, 0.865, 0.16), "papel", 0, 8)
done("bancada_tubos")

bench()
bx((0.66, 0.4, 0.42), (-0.98, 1.05, -0.1), "aco_sala", 0.04)
bx((0.46, 0.24, 0.02), (-0.98, 1.07, 0.115), "tela_sala", 0)
bx((0.3, 0.05, 0.3), (0.05, 0.875, 0.0), "ferro", 0.01)
tube((0.05, 0.88, -0.1), (0.05, 1.2, -0.1), 0.035, "aco_claro", 8)
tube((0.05, 1.28, 0.06), (0.05, 1.0, 0.0), 0.05, "ferro", 10)
for i in range(6):
    x = 0.5 + 0.11 * (i % 3)
    turned([(0.045, 0), (0.045, 0.1), (0.02, 0.13), (0.02, 0.17)], (x, 0.85, -0.16 + 0.14 * (i // 3)),
           ("frasco_ambar", "frasco_verde", "louca")[i % 3], 10)
turned([(0.24, 0), (0.24, 0.24), (0.18, 0.3)], (1.12, 0.85, -0.04), "aco_claro", 16)
turned([(0.17, 0), (0.17, 0.02)], (1.12, 1.15, -0.04), "ferro", 16)
bx((0.34, 0.02, 0.24), (0.55, 0.86, 0.24), "papel", 0, -10)
done("bancada_analise")

bx((0.94, 0.1, 0.56), (0, 0.05, 0), "aco_fundo", 0)
for x in (-0.45, 0.45):
    bx((0.05, 1.42, 0.6), (x, 0.79, 0), "aco_claro", 0.008)
bx((0.94, 0.05, 0.6), (0, 1.5, 0), "aco_claro", 0.01)
bx((0.9, 1.4, 0.04), (0, 0.8, -0.27), "aco_sala", 0)
for y in (0.12, 0.5, 0.86, 1.2):
    bx((0.86, 0.03, 0.5), (0, y, 0), "aco_claro", 0)
    for i in range(5):
        tall = 0.12 + 0.05 * ((i * 3 + int(y * 10)) % 3)
        turned([(0.055, 0), (0.055, tall), (0.025, tall + 0.03), (0.025, tall + 0.06)], (-0.34 + 0.17 * i, y + 0.015, 0.02),
               ("frasco_ambar", "frasco_verde", "louca", "aco_sala")[(i + int(y * 7)) % 4], 9)
for x in (-0.22, 0.22):
    bx((0.42, 1.36, 0.015), (x, 0.82, 0.29), "vidro_sala", 0)
done("armario_lab")

bx((0.86, 1.5, 0.66), (0, 0.78, 0), "aco_claro", 0.03)
bx((0.76, 0.62, 0.03), (0, 1.12, 0.335), "aco_sala", 0.02)
bx((0.76, 0.56, 0.03), (0, 0.44, 0.335), "aco_sala", 0.02)
for y in (0.95, 0.66):
    bx((0.04, 0.24, 0.05), (0.31, y, 0.37), "ferro", 0.01)
bx((0.22, 0.1, 0.02), (-0.18, 1.3, 0.35), "tela_sala", 0)
done("geladeira_lab")

# ---------- Dormitório ----------

# A cama da base tem o comprimento em z e a cabeceira atrás; aqui a cabeceira fica em -x.
for name, new in (("bed", "cama"), ("bed_messy", "cama_desfeita")):
    from_base(name, 90, (0.86, 1.0, 0.96))
    done(new)

# ---------- Refeitório, celas, tanques, arquivo: no lugar da parede do meio da sala ----------

bx((2.96, 0.12, 0.9), (0, 0.06, 0), "aco_fundo", 0)
for x in (-1.0, 0.0, 1.0):
    bx((0.96, 0.84, 0.94), (x, 0.52, 0), "aco_sala", 0.012)
    bx((0.8, 0.6, 0.02), (x, 0.52, 0.475), "persiana_sala", 0)
    bx((0.8, 0.6, 0.02), (x, 0.52, -0.475), "persiana_sala", 0)
bx((3.0, 0.06, 1.0), (0, 0.97, 0), "aco_claro", 0.012)
for i, x in enumerate((-1.1, -0.72, -0.34)):
    bx((0.34, 0.05, 0.6), (x, 1.01, 0.08), "ferro", 0.012)
    bx((0.28, 0.02, 0.52), (x, 1.03, 0.08), ("madeira", "la", "madeira_clara")[i], 0)
turned([(0.2, 0), (0.22, 0.26), (0.23, 0.28), (0.2, 0.28)], (0.5, 1.0, -0.08), "aco_claro", 16)
turned([(0.16, 0), (0.17, 0.2), (0.18, 0.21), (0.05, 0.24)], (0.98, 1.0, 0.1), "aco_claro", 16)
for i in range(4):
    turned([(0.1, 0), (0.12, 0.02)], (1.26, 1.0 + 0.022 * i, -0.2), "louca", 14)
for x in (-1.4, 1.4):
    bx((0.04, 0.34, 0.04), (x, 1.17, -0.36), "aco_claro", 0)
bx((2.86, 0.04, 0.26), (0, 1.34, -0.36), "aco_claro", 0.008)
done("balcao_3")


def bars(length):
    bx((length, 1.02, 0.34), (0, 0.51, 0), "aco_sala", 0.02)
    bx((length, 0.07, 0.42), (0, 1.05, 0), "aco_fundo", 0.012)
    n = max(int(length / 0.155), 3)
    for i in range(n):
        x = (i + 0.5) / n * (length - 0.08) - (length - 0.08) / 2
        tube((x, 1.06, 0), (x, 1.84, 0), 0.02, "aco_claro", 6)
    bx((length, 0.07, 0.12), (0, 1.86, 0), "aco_sala", 0.01)
    for x in (-length / 2 + 0.06, length / 2 - 0.06):
        bx((0.12, 1.9, 0.16), (x, 0.95, 0), "aco_sala", 0.012)
    for i in range(int(length)):
        bx((0.62, 0.52, 0.02), ((i + 0.5) - length / 2, 0.56, 0.175), "aco_fundo", 0.01)


bars(4.0)
done("grade_4")
bars(3.0)
done("grade_3")
bars(1.0)
done("grade_1")


def tank(extra):
    turned([(0.96, 0), (0.96, 0.1), (0.9, 0.14)], (0, 0, 0), "aco_fundo", 28)
    turned([(0.86, 0.1), (0.86, 0.28), (0.885, 0.3), (0.86, 0.32), (0.86, 0.72), (0.885, 0.74), (0.86, 0.76), (0.86, 1.02),
            (0.8, 1.14), (0.62, 1.24), (0.34, 1.3), (0.33, 1.32)], (0, 0, 0), "aco_sala", 28)
    turned([(0.26, 1.28), (0.26, 1.38), (0.2, 1.42)], (0, 0, 0), "aco_claro", 16)
    for i in range(8):
        a = i * math.tau / 8
        turned([(0.03, 1.38), (0.03, 1.41)], (0.23 * math.cos(a), 0, 0.23 * math.sin(a)), "ferro", 6)
    extra()


def plumbing():
    kit("pipe-large-valve", (0.1, 0.36, 0.82), 90, 0.42, "peca_cano")
    bend(p3([(-0.5, 1.1, 0.5), (-0.5, 1.4, 0.5), (-0.5, 1.4, -0.5), (-0.5, 1.05, -0.5)]), 0.07, "cano_sala", 0.12, 10)
    turned([(0.12, 0), (0.12, 0.05)], (-0.32, 0.8, 0.8), "louca", 14, "z")


def ladder():
    for x in (0.28, 0.6):
        tube((x, 0.0, 0.86), (x, 1.36, 0.8), 0.022, "aco_claro", 6)
    for i in range(6):
        tube((0.28, 0.2 + 0.2 * i, 0.855 - 0.009 * i), (0.6, 0.2 + 0.2 * i, 0.855 - 0.009 * i), 0.016, "aco_claro", 6)
    bend(p3([(-0.95, 0.0, 0.3), (-0.95, 0.9, 0.3), (-0.5, 1.2, 0.2)]), 0.06, "cano_sala", 0.14, 10)
    bx((0.44, 0.3, 0.03), (-0.3, 0.62, 0.84), "tinta_branca", 0.006, 18)


tank(plumbing)
done("tanque_registro")
tank(ladder)
done("tanque_escada")


def rack(length):
    n = max(round(length), 1)
    for i in range(n + 1):
        x = -length / 2 + 0.05 + i * (length - 0.1) / n
        for z in (-0.4, 0.4):
            bx((0.05, 1.36, 0.05), (x, 0.68, z), "aco_sala", 0)
    for y in (0.1, 0.52, 0.94):
        bx((length - 0.04, 0.04, 0.88), (0, y, 0), "aco_sala", 0.006)
    x = -length / 2 + 0.14
    while x < length / 2 - 0.34:
        for y in (0.12, 0.54, 0.96):
            for z in (-0.2, 0.22):
                if random.random() < 0.16:
                    continue
                w = random.uniform(0.24, 0.32)
                h = random.uniform(0.26, 0.34)
                mat = random.choice(("papel", "peca_arquivo", "peca_arquivo", "chapa"))
                bx((w, h, 0.36), (x + w / 2, y + h / 2, z), mat, 0.008, random.uniform(-4, 4))
                if z > 0:
                    bx((w * 0.5, 0.09, 0.01), (x + w / 2, y + h * 0.5, z + 0.186), "tinta_branca", 0)
        x += 0.36


for size in (4, 3, 2, 1):
    rack(float(size))
    done("estante_arquivo_%d" % size)

for i in range(4):
    x = -0.69 + 0.46 * i
    bx((0.44, 1.24, 0.66), (x, 0.64, -0.04), ("aco_sala", "chapa")[i in (1, 2)], 0.012)
    for k in range(4):
        out = 0.22 if (i, k) == (2, 2) else 0.0
        bx((0.39, 0.26, 0.03 + out), (x, 0.2 + 0.29 * k, 0.305 + out / 2), ("aco_sala", "chapa")[i in (1, 2)], 0.008)
        bx((0.12, 0.02, 0.03), (x, 0.17 + 0.29 * k, 0.34 + out), "aco_claro", 0)
        bx((0.12, 0.06, 0.01), (x, 0.25 + 0.29 * k, 0.327 + out), "papel", 0)
bx((0.36, 0.14, 0.28), (-0.62, 1.33, -0.05), "papel", 0.004, 9)
bx((0.34, 0.24, 0.3), (0.5, 1.38, -0.05), "peca_arquivo", 0.006, -6)
done("arquivos_2")


def bag(size, at, angle):
    """Saco de areia: caixa de canto cortado uma vez só. A pilha tem dezenas e a sombra lisa já arredonda."""
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1.0, matrix=Matrix.Diagonal((*size, 1)))
    bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=0.075, segments=1, affect="EDGES")
    oficina.spun(mesh, at, [("Z", angle)])
    oficina.add(mesh, "saco_sala", True, 80)


def sacks(length):
    n = max(round(length / 0.5), 2)
    for row in range(5):
        count = n if row % 2 == 0 else n - 1
        for i in range(count):
            x = (i - (count - 1) / 2) * length / n
            for z in (-0.2, 0.22):
                bag((length / n * 1.04, 0.4, 0.24), (x, -z, 0.11 + 0.205 * row), random.uniform(-5, 5))


sacks(2.0)
done("sacos_2")
sacks(1.0)
done("sacos_1")
