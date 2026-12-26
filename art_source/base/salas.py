"""A planta da base da G.A.S. Rodar de novo reescreve as salas:

    python art_source/base/salas.py [nomes]
    tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path . --import

Escreve levels/base/rooms/<sala>.tscn (e a tinta do chão), levels/base/base.tscn e a rocha em volta.
Quem mexer numa sala no editor não deve rodar isto de novo para ela.
"""

import json
import math
import os
import struct
import sys

from planta import (COLD, DOOR, FAR, HOME, NEAR, PROPS, THICK, WARM, WHITE, Room, Scene, color, num, placed, vec)

# Canto de trás de cada sala no mundo do clube, que é o bar.
PLAN = {
    "bar": (-9.0, -7.0, 18.0, 14.0), "hall": (-18.0, -20.5, 18.6, 10.0), "dorm": (-24.0, -7.5, 11.4, 9.0), "washroom": (-21.2, 4.7, 7.2, 6.5),
    "training": (4.0, -24.5, 9.5, 13.0), "exit": (-10.5, -32.0, 11.0, 8.0),
}
BAR_X, DORM_X, WASH_X, TRAIN_Z = -5.0, -14.8, -16.2, -15.5
GOODS = "res://levels/lobby/props/goods/%s.glb"
GUNS = "res://agents/weapons/%s.glb"


def bar():
    x0, z0, w, d = PLAN["bar"]
    planks = {"skin": "wood_floor", "tint": (0.27, 0.19, 0.165), "mean": 0.1401, "tile": 2.6, "slab": 0.0,
              "rough_base": 0.5, "grain": 0.9}
    parquet = {**planks, "skin": "herringbone_parquet", "tint": (0.33, 0.205, 0.165), "mean": 0.1923, "tile": 2.4}
    checks = {"skin": "floor_tiles_06", "tint": (0.33, 0.31, 0.33), "mean": 0.1781, "tile": 2.32, "slab": 0.0,
              "rough_base": 0.3, "grain": 0.95, "shine": 0.2}
    r = Room("bar", (x0, z0), w, d, "parede_bar", [("N", BAR_X - x0)], far=3.0, wooden=True, zones=[
        ((0, 0, 5.8, 3.9), {"tint": (0.315, 0.31, 0.32)}), ((0, 3.9, 5.8, 7.9), checks), ((0, 11.8, 5.8, 2.2), planks),
        ((5.8, 0, 12.2, 3.2), planks), ((5.8, 3.2, 4.0, 6.6), parquet), ((9.8, 3.2, 4.0, 6.6), parquet),
        ((13.8, 3.2, 4.2, 6.6), parquet), ((5.8, 9.8, 6.1, 4.2), planks), ((11.9, 9.8, 6.1, 4.2), planks)])
    red, amber, shade = (1.0, 0.32, 0.26), (1.0, 0.62, 0.32), (1.0, 0.6, 0.38)

    def panels(side, first, count):
        """O clube montado por cima do concreto: lambri, tecido e fio de latão entre as vigas."""
        for i in range(count):
            k = first + i
            at = (k, 0, 0) if side == "N" else (0, 0, k)
            r.prop("wainscot", at, 0 if side == "N" else 90, shadow=None)
        mid, long = first + (count - 1) / 2, count - 0.04
        for name, y, tall, thick, skin in (("Fabric", 1.0, 1.02, 0.03, "painel"), ("Trim", 2.02, 0.04, 0.05, "latao")):
            r.cube(name, (long, tall, thick) if side == "N" else (thick, tall, long),
                   (mid, y, thick / 2) if side == "N" else (thick / 2, y, mid), skin)

    def table(x, z, seats, piece="cabaret_table", energy=2.5):
        """Mesa com o abajur dela. `seats`: (dx, dz, número e letra, o que faz); sem ninguém, só o banco."""
        wide = 0.92 if piece == "cabaret_table" else 0.62
        r.prop(piece, (x, 0, z), 0, solid=(wide, wide), shadow=(wide * 0.8, wide * 0.8), name="Table")
        r.lamp((x, 1.55, z), shade, energy, 2.7, "TableLamp")
        for dx, dz, tag, doing in seats:
            at = (x + dx, 0, z + dz)
            # Meio virado para a mesa, meio para o palco.
            yaw = math.degrees(math.atan2(dx, dz + 0.5))
            if tag:
                r.patron(tag, doing, at, yaw, True)
            else:
                r.prop("club_stool", at, 0, solid=(0.42, 0.42))

    # Balcão: xadrez, couro, pedra e o fundo aceso.
    r.prop("bar_back", (0, 0, 7.8), 90, solid=(7.5, 0.5))
    r.prop("bar_counter", (2.4, 0, 7.8), 90, solid=(7.1, 0.94))
    for z in (4.32, 11.28):
        r.prop("bar_flap", (1.24, 0, z), 0, (1, 1, 1), solid=None, shadow=(1.4, 0.14), name="Flap", pitch=0)
        r.block(1.6, 0.14, (1.24, z))
    # O estrado do barman: ShopFront.STEP de altura.
    r.cube("Step", (0.9, 0.42, 6.6), (1.4, 0, 7.8), "tabua")
    r.prop("neon", (0.03, 2.72, 7.8), 90, shadow=None)
    r.prop("beer_tap", (2.35, 0.873, 9.95), 90, shadow=None)
    r.prop("register", (2.32, 0.873, 10.75), -90, shadow=None)
    r.prop("banker_lamp", (2.45, 0.873, 4.72), 90, 1.15, shadow=None)
    r.prop("helmet", (0.24, 2.4, 4.75), 60, 1.2, shadow=None)
    r.prop("ammo_box", (0.24, 2.4, 10.8), 90, 0.8, shadow=None)
    for z, tag, doing in ((5.0, "4E", "DRINK"), (6.4, "3F", "DRINK"), (8.0, "5D", "SMOKE"), (9.4, "2D", "DRINK")):
        r.patron(tag, doing, (3.45, 0, z), 90, True, 0.22)
    for z in (5.25, 9.2):
        r.prop("tumbler", (2.62, 0.873, z), 0, 1.0, shadow=None)
    r.prop("res://levels/lobby/props/bar_stool.glb", (3.4, 0, 10.7), 0, solid=(0.45, 0.45), name="EmptyStool")
    # Balaustrada: separa quem está no balcão de quem está nas mesas.
    for z in (5.3, 6.92, 8.54):
        r.prop("balustrade", (5.8, 0, z), 90, solid=(1.66, 0.16))
    # Palco: tablado de tábua, ribalta e boca de cena.
    r.cube("Stage", (7.6, 0.4, 3.0), (12.8, 0, 1.5), "tabua")
    r.block(7.6, 3.06, (12.8, 1.53))
    r.shade((7.7, 3.1), (12.8, 0, 1.55))
    r.prop("stage_front", (12.8, 0, 3.0), 0, shadow=None)
    r.prop("stage_side", (16.6, 0, 1.5), 90, shadow=None)
    r.prop("stage_curtain", (12.8, 0.4, 0.12), 0, shadow=None)
    r.prop("proscenium", (12.8, 0, 0.36), 0, shadow=None)
    for x in (8.8, 16.8):
        r.block(0.4, 0.4, (x, 0.36))
    # Ao lado do palco, as caixas da banda.
    r.prop("road_case", (17.42, 0, 0.75), 90, solid=(0.98, 0.56))
    r.prop("amp", (17.42, 0.62, 0.75), 78, shadow=None)
    r.prop("road_case", (17.42, 0, 1.95), 84, solid=(0.98, 0.56))
    r.prop("barrel", (17.45, 0, 3.1), 0, solid=(0.6, 0.6))
    # Mesas em arco, viradas para o palco.
    table(10.2, 5.05, [(-0.98, 0.35, "3C", "TALK"), (0.62, 0.86, "1C", "TALK")])
    table(13.1, 4.95, [(-0.8, 0.7, "5C", "SMOKE"), (0.95, 0.42, "", "")])
    table(16.0, 5.05, [(-0.78, 0.72, "2B", "DRINK"), (0.72, 0.8, "4B", "TALK")])
    table(8.4, 7.75, [(-0.55, 0.9, "1A", "SMOKE"), (0.95, 0.4, "", "")])
    table(12.1, 7.75, [(-0.98, 0.3, "", ""), (0.75, 0.75, "3D", "TALK")])
    table(15.4, 7.75, [(-0.9, 0.52, "4D", "DRINK"), (0.9, 0.52, "1D", "TALK")])
    # Sofás baixos na beira da frente, de costas para a câmera.
    for x in (7.5, 10.2):
        r.prop("sofa_low", (x, 0, 13.5), 180, solid=(2.32, 0.76))
    r.patron("5E", "DRINK", (7.05, 0, 13.46), -20, True)
    r.patron("2E", "SMOKE", (10.6, 0, 13.46), 12, True)
    r.prop("ammo_box", (7.7, 0, 12.4), 8, 1.25, solid=(0.86, 0.58))
    r.prop("cocktail", (7.55, 0.5, 12.38), 0, 1.0, shadow=None)
    r.prop("tumbler", (7.95, 0.5, 12.46), 0, 1.0, shadow=None)
    r.prop("side_table", (10.2, 0, 12.4), 0, solid=(0.62, 0.62), shadow=(0.6, 0.6))
    r.lamp((9.0, 1.6, 12.3), shade, 2.4, 2.9)
    # Cabine do canto, debaixo dos cartazes.
    panels("W", 12.1, 2)
    r.prop("sofa", (0.5, 0, 12.75), 90, solid=(2.2, 0.8))
    r.patron("4A", "TALK", (0.52, 0, 12.3), -100, True)
    r.prop("side_table", (1.62, 0, 12.75), 0, solid=(0.62, 0.62), shadow=(0.6, 0.6))
    r.lamp((1.5, 1.6, 12.7), shade, 2.0, 3.2)
    for i, (file, z) in enumerate((("shark", 12.05), ("quickstep", 12.8), ("meteoro", 13.55))):
        r.picture("res://levels/lobby/posters/%s.jpg" % file, (0.04, 1.52, z), 90, 0.6, 0.9, "poster_frame", "Poster")
    # Memorial, a mesa de quem não voltou e as fotos da casa.
    panels("N", 5.95, 3)
    board = r.scene.node("Memorial", r.look, transform=placed((6.5, 1.5, 0.06)), paths=("spot",),
                         script=r.scene.res("res://levels/base/memorial.gd", "Script"), spot='NodePath("../../Spots/Toast")')
    r.scene.node("Board", board, instance=PROPS + "memorial.glb")
    r.prop("reserved_table", (6.5, 0, 0.72), 0, solid=(0.8, 0.8))
    r.prop("club_stool", (7.35, 0, 0.8), 0, solid=(0.42, 0.42))
    r.spot("Toast", (6.5, 1.85), "BRINDE", ["Look/Memorial"], for_guests="true", prompt_height=2.35)
    r.lamp((6.6, 1.5, 1.1), amber, 1.1, 2.8)
    for file, x, y in (("turma", 8.0, 1.88), ("heroi", 8.0, 1.2)):
        r.picture("res://levels/base/photos/%s.jpg" % file, (x, y, 0.05), 0, 0.72, 0.54, "photo_frame")
    # Canto de jogo, no concreto do bunker: dardos, fliperama e barril.
    r.prop("arcade", (0.62, 0, 0.46), 0, solid=(0.8, 0.8))
    r.prop("arcade", (1.52, 0, 0.46), 0, solid=(0.8, 0.8))
    r.prop("dart_board", (0.03, 1.45, 2.35), 90, shadow=None)
    ring = r.scene.sub("ring", "TorusMesh", inner_radius="0.034", outer_radius="0.056", rings="20", ring_segments="6")
    darts = r.scene.node("Darts", r.look, transform=placed((0.03, 1.45, 2.35), 90),
                         paths=("spot", "aim", "total_text", "best_text"),
                         script=r.scene.res("res://levels/base/darts.gd", "Script"), spot='NodePath("../../Spots/Darts")',
                         aim='NodePath("Aim")', total_text='NodePath("../Total")', best_text='NodePath("../Best")')
    r.scene.node("Aim", darts, "MeshInstance3D", transform=placed((0, 0, 0.12), pitch=90), mesh=ring,
                 surface_material_override__0=r.skin("luz_vermelha"))
    for name, word, z in (("Total", "JOGO", 3.12), ("Best", "TOP", 1.58)):
        r.label(word, (0.13, 1.72, z), 90, 0.12, (0.8, 0.78, 0.72), name=name + "Word")
        r.label("0", (0.13, 1.42, z), 90, 0.22, (1.0, 0.84, 0.6), name=name)
    r.spot("Darts", (2.35, 2.35), "DARDOS", ["Look/DartBoard"], for_guests="true", reach=1.0, prompt_height=2.3)
    r.lamp((1.2, 2.3, 2.5), amber, 1.3, 3.0)
    r.lamp((1.1, 1.2, 1.5), (0.62, 0.3, 1.0), 1.0, 2.6)
    # Sinuca, com a luz só dela.
    r.prop("pool_table", (15.1, 0, 11.4), 0, solid=(2.26, 1.3))
    r.lamp((15.1, 1.95, 11.4), WARM, 3.4, 2.8)
    r.patron("3B", "TALK", (13.55, 0, 11.3), -90, stance="lean")
    r.prop("barrel", (17.4, 0, 12.6), 0, solid=(0.6, 0.6))
    r.prop("tumbler", (17.35, 0.785, 12.5), 0, 1.0, shadow=None)
    r.patron("2A", "TALK", (16.75, 0, 12.75), -80, stance="lean")
    # O bunker por trás: vigas, canos e a porta.
    for x in (5.42, 8.5):
        r.prop("pillar", (x, 0, 0.0), 0, (1, 1.25, 1), shadow=None)
    for z in (3.95, 11.62, 13.9):
        r.prop("pillar", (0.0, 0, z), 90, (1, 1.25, 1), shadow=None)
    r.pipes("N", [(-0.2, 2.5), (5.5, 8.5)], 2.55, 0.16)
    r.pipes("W", [(0.1, 3.9), (11.6, 14.0)], 2.55, 0.16)
    r.prop("pipe_valve", (7.2, 2.55, 0.16), 0, shadow=None)
    r.sign("SAÍDA", (BAR_X - x0, 2.45, -0.02), 0)
    # O nome antigo da sala, de antes de virar clube.
    r.label("REFEITÓRIO", (1.22, 2.02, 0.012), 0, 0.24, (0.5, 0.49, 0.47), name="OldName", transparency="0.35")
    # Fio de latão onde um piso encosta no outro.
    for x, z, wide, deep in ((2.9, 3.9, 5.8, 0.05), (2.9, 11.8, 5.8, 0.05), (5.8, 7.85, 0.05, 7.95),
                             (11.9, 9.8, 12.2, 0.05)):
        r.cube("Strip", (wide, 0.012, deep), (x, 0, z), "latao")
    r.marks.arrow(4.0, 1.9, (0, -1), 0.8)
    for at, tint, energy, reach in (((12.6, 3.5, 2.9), WARM, 3.4, 6.2), ((12.8, 2.3, 1.1), red, 1.5, 3.1),
                                    ((1.45, 2.0, 6.1), amber, 1.9, 4.0), ((1.45, 2.0, 9.6), amber, 1.9, 4.0),
                                    ((0.8, 2.5, 7.8), red, 1.1, 2.6), ((4.1, 2.3, 1.5), COLD, 1.0, 3.6)):
        r.lamp(at, tint, energy, reach)
    r.save()


def hall():
    x0, z0, w, d = PLAN["hall"]
    r = Room("hall", (x0, z0), w, d, "parede_salao",
             [("N", BAR_X - x0), ("S", BAR_X - x0), ("S", DORM_X - x0), ("E", TRAIN_Z - z0)],
             floor={"skin": "large_floor_tiles_02", "tint": (0.375, 0.365, 0.37), "mean": 0.1848, "tile": 3.6,
                    "slab": 0.0, "rough_base": 0.55, "grain": 0.5, "walk_a": (11.7, 0.0, 2.6, 10.0),
                    "walk_b": (14.3, 3.7, 4.3, 2.6)})
    trophies = {}

    def stand(key, at, big=False, name=None):
        top = 0.94 if big else 0.56
        front = 1.62 if big else 0.86
        base = r.scene.node(name or key.title().replace("_", ""), r.look, transform=placed((at[0], 0, at[1]), 45),
                            paths=("spot",), script=r.scene.res("res://levels/base/trophy_stand.gd", "Script"),
                            trophy=r.scene.res("res://data/trophies/%s.tres" % key, "Resource"),
                            spot='NodePath("../../Spots/%s")' % (name or key.title().replace("_", "")))
        r.scene.node("Base", base, instance=PROPS + ("pedestal_big" if big else "pedestal") + ".glb")
        r.scene.node("Top", base, "Marker3D", transform=placed((0, top, 0)))
        plate = r.scene.node("Plate", base, transform=placed((0, 0, front)))
        r.scene.node("Board", plate, instance=PROPS + "plaque.glb")
        r.scene.node("Words", plate, "Label3D", transform=placed((0, 0.42, 0.045), 0, pitch=-35),
                     pixel_size="0.0019", outline_size="0", font_size="128", line_spacing="-34",
                     text='"0/0"', font=r.scene.res("res://ui/style/gas_heavy.ttf", "FontFile"))
        size = 2.6 if big else 1.22
        r.block(size, size, at, 45)
        r.shade((size + 0.1, size + 0.1), (at[0], 0, at[1]), 45, 0.16)
        a = 0.7071 * front
        r.block(1.6, 0.4, (at[0] + a, at[1] + a), 45)
        r.shade((1.6, 0.3), (at[0] + a, 0, at[1] + a), 45, 0.08, 0.5)
        reach = 0.7071 * (front + 0.95)
        r.spot(name or key.title().replace("_", ""), (at[0] + reach, at[1] + reach), key.upper(),
               ["Look/" + base.split("/")[-1] + "/Top"], for_guests="true", reach=1.05,
               prompt_height=3.4 if big else 2.35)
        trophies[key] = at

    # A maior peça do salão é do herói que levou o crédito: fica no canto, para onde a vista vai.
    stand("extra", (2.15, 2.15), True)
    for i, key in enumerate(("shadow_hunter", "feast", "heavy", "deep")):
        x = 4.75 + 1.9 * i
        r.prop("niche", (x, 0, 0.1), 0, shadow=None)
        stand(key, (x, 0.98))
    for i, key in enumerate(("digger", "overtime")):
        x = 15.35 + 1.9 * i
        r.prop("niche", (x, 0, 0.1), 0, shadow=None)
        stand(key, (x, 0.98))
    for i, key in enumerate(("villain", "doctor", "matriarch")):
        stand(key, (5.2 + 2.3 * i, 7.35))
    for i, key in enumerate(("first", "alpha", "standing")):
        z = 4.4 + 1.9 * i
        r.prop("niche", (0.1, 0, z), 90, shadow=None)
        stand(key, (0.98, z))
    for x, z, yaw in ((3.55, 0.16, 0), (0.16, 3.2, 90)):
        r.prop("pillar", (x, 0, z) if yaw == 0 else (x, 0, z), yaw, shadow=None)
    r.prop("bench", (16.4, 0, 8.4), 0, solid=(1.9, 0.4))
    r.prop("mop", (18.05, 0, 9.1), 20, solid=(0.4, 0.4))
    r.marks.text("HALL DA FAMA", 7.6, 4.55, 0.95)
    r.marks.line([(11.7, 0), (11.7, 10)], 0.07)
    r.marks.line([(14.3, 0), (14.3, 3.7), (18.6, 3.7)], 0.07)
    r.marks.line([(18.6, 6.3), (14.3, 6.3), (14.3, 10)], 0.07)
    r.marks.text("SAÍDA", 13.0, 2.2, 0.5)
    r.marks.arrow(13.0, 1.2, (0, -1), 0.7)
    r.marks.text("BAR", 13.0, 7.9, 0.5)
    r.marks.arrow(13.0, 8.9, (0, 1), 0.7)
    r.marks.text("TREINO", 16.4, 4.6, 0.5)
    r.marks.arrow(16.4, 5.5, (1, 0), 0.7)
    r.marks.text("DORMITÓRIO", 6.3, 9.2, 0.4)
    r.marks.arrow(3.2, 9.2, (0, 1), 0.7)
    r.sign("SAÍDA", (13.0, 2.45, -0.02), 0)
    for at, tint, energy, reach in (((2.6, 3.3, 2.6), WHITE, 2.6, 5.2), ((5.9, 2.7, 1.7), WHITE, 1.7, 4.2),
                                    ((9.5, 2.7, 1.7), WHITE, 1.7, 4.2), ((16.6, 2.7, 1.7), WHITE, 1.7, 4.2),
                                    ((7.5, 3.2, 8.4), WHITE, 2.1, 5.4), ((1.8, 2.9, 6.8), WHITE, 1.9, 4.6),
                                    ((14.2, 3.0, 6.2), WARM, 1.5, 5.2)):
        r.lamp(at, tint, energy, reach)
    r.save()


def dorm():
    x0, z0, w, d = PLAN["dorm"]
    r = Room("dorm", (x0, z0), w, d, "parede_dormitorio", [("N", DORM_X - x0), ("S", WASH_X - x0)], wooden=True,
             floor={"skin": "wood_floor", "tint": (0.33, 0.27, 0.24), "mean": 0.1401, "tile": 2.6, "slab": 0.0,
                    "rough_base": 0.62, "grain": 0.75})
    # Cinco camas, uma por número: três na parede do fundo, duas na da esquerda. (cama, armário, giro)
    bays = [((0.95, 1.18), (2.08, 0.34), 0), ((3.3, 1.18), (4.43, 0.34), 0), ((5.65, 1.18), (6.78, 0.34), 0),
            ((1.18, 4.55), (0.34, 3.42), 90), ((1.18, 6.95), (0.34, 5.82), 90)]
    for i, (bed, locker, yaw) in enumerate(bays):
        n = i + 1
        r.prop("bed_messy" if n == 4 else "bed", (bed[0], 0, bed[1]), yaw, solid=(1.06, 2.05), name="Bed%d" % n)
        closet = r.prop("wardrobe", (locker[0], 0, locker[1]), yaw, solid=(1.04, 0.62), name="Locker%d" % n)
        front = (locker[0], locker[1] + 0.32) if yaw == 0 else (locker[0] + 0.32, locker[1])
        r.label(str(n), (front[0], 1.18, front[1]), yaw, 0.46, (0.86, 0.84, 0.78), name="Number%d" % n)
        out = (locker[0], 1.12) if yaw == 0 else (1.12, locker[1])
        r.spot("Locker%d" % n, out, "ARMÁRIO", [closet], groups=("base_lockers",), reach=0.95)
        # O número no chão, no pé da cama.
        foot = (bed[0], 2.75) if yaw == 0 else (2.75, bed[1])
        if n == 3:  # divide o pé da cama com o rádio
            foot = (6.15, 2.75)
        r.marks.text(str(n), foot[0], foot[1], 0.62)
    # 1, Líder: arrumado, com a formação desenhada na parede.
    r.prop("blackboard", (0.95, 1.55, 0.06), 0, shadow=None)
    r.prop("helmet", (2.08, 1.93, 0.34), 25, 1.15, shadow=None)
    # 2, Sniper: a arma na parede e a roupa de mato secando.
    r.prop(GUNS % "sniper_rifle", (3.3, 1.5, 0.1), 0, 1.5, shadow=None, name="WallRifle")
    r.prop(GOODS % "ghillie", (4.43, 1.92, 0.34), 0, 1.4, shadow=None)
    # 3, Comunicador: rádio ligado a noite toda.
    r.prop("radio", (5.48, 0, 2.5), 0, 1.0, solid=(0.7, 0.4), shadow=None)
    r.prop("ear_muffs", (6.6, 1.93, 0.3), 30, 1.5, shadow=None)
    r.prop("ammo_box", (7.0, 1.92, 0.34), 90, 0.6, shadow=None)
    # 4, Fuzileiro: cama por fazer, halteres e o bicho de pelúcia.
    r.figure("res://enemies/models/tanque.glb", (0.42, 0.62, 4.3), 70, 0.42, "roar", 0.1, "la", "Plush")
    r.prop(GUNS % "assault_rifle", (0.12, 1.5, 4.55), 90, 1.5, shadow=None, name="WallAssault")
    r.prop("trunk", (2.62, 0, 4.0), 78, 0.9, solid=(0.8, 0.45))
    # 5, Médico: a maleta, e o que sobrou do último paciente.
    r.prop(GOODS % "medkit", (0.34, 1.93, 5.7), 70, 1.5, shadow=None)
    r.prop(GOODS % "antidote", (0.3, 1.93, 6.1), 90, 1.4, shadow=None)
    r.prop(GOODS % "gas_capsule", (0.42, 1.93, 5.45), 90, 1.4, shadow=None)
    r.prop("trunk", (2.65, 0, 7.5), 95, 0.9, solid=(0.8, 0.45))
    # Mesa de cartas no meio.
    r.prop("mess_table", (5.5, 0, 5.4), 0, solid=(1.95, 0.8))
    r.prop("bench", (5.5, 0, 6.2), 0, solid=(1.85, 0.36))
    r.patron("2F", "TALK", (4.95, 0, 4.55), 180, True)
    r.patron("5G", "DRINK", (6.15, 0, 4.55), 180, True)
    cards = ((5.0, 5.2, 15), (5.12, 5.3, -20), (5.6, 5.45, 40), (5.9, 5.2, 5), (6.05, 5.32, -12), (5.35, 5.6, 80),
             (5.55, 5.62, 95))
    for x, z, yaw in cards:
        r.cube("Card", (0.09, 0.012, 0.13), (x, 0.632, z), "papel", yaw)
    for file, y, z in (("cacada", 1.62, 7.98), ("dupla", 1.44, 8.5)):
        r.picture("res://levels/base/photos/%s.jpg" % file, (0.05, y, z), 90, 0.72, 0.54, "photo_frame", scale=0.62)
    r.prop("crate", (0.9, 0, 8.35), 0, solid=(1.3, 0.62))
    r.prop(GOODS % "boots", (0.8, 0.48, 8.35), 30, 1.5, shadow=None)
    for i in range(5):
        r.prop(GOODS % "boots", (10.95, 0, 3.6 + 0.62 * i), 90 + (0, 8, -5, 34, 3)[i], 1.5, shadow=(0.3, 0.3))
    r.prop("laundry", (10.95, 0, 7.1), 0, solid=(0.5, 0.5))
    r.pipes("N", [(-0.2, 7.5)], 2.12, 0.16)
    r.pipes("W", [(0.1, 9.0)], 2.12, 0.16)
    r.prop("pipe_valve", (2.95, 2.12, 0.16), 0, shadow=None)
    for x, z in ((3.85, -0.02), (7.45, 0.1)):
        r.prop("pillar", (x, 0, z), 0, shadow=None)
    r.marks.text("BANHEIRO", 9.4, 8.2, 0.36)
    r.marks.arrow(7.4, 8.15, (0, 1), 0.62)
    for x, y, z in ((2.1, 2.1, 0.32), (3.25, 1.98, 0.05), (5.6, 1.98, 0.05)):
        r.prop("cage_lamp", (x, y, z), 0, 1.0, shadow=None)
    for at, tint, energy, reach in (((2.0, 1.9, 1.5), WARM, 1.6, 4.0), ((6.0, 1.9, 1.5), WARM, 1.6, 4.0),
                                    ((1.5, 1.9, 5.2), WARM, 1.6, 4.2), ((5.5, 2.3, 5.3), WARM, 2.2, 4.4),
                                    ((9.4, 2.6, 4.2), WARM, 1.1, 5.0)):
        r.lamp(at, tint, energy, reach)
    r.save()


def washroom():
    x0, z0, w, d = PLAN["washroom"]
    r = Room("washroom", (x0, z0), w, d, "parede_azulejo", [("N", WASH_X - x0)], outside="parede_saida",
             floor={"skin": "large_floor_tiles_02", "tint": (0.47, 0.475, 0.465), "mean": 0.1848, "tile": 2.4,
                    "slab": 0.0, "rough_base": 0.35, "grain": 0.4, "shine": 0.3})
    # Três cabines baixas: uma ocupada, uma para usar, uma interditada.
    for i in range(4):
        r.prop("stall_wall", (0.08 + 1.06 * i, 0, 0.78), 0, solid=(0.12, 1.55), shadow=(0.1, 1.5))
    for i in range(3):
        x = 0.61 + 1.06 * i
        r.prop("toilet", (x, 0, 0.42), 0, solid=(0.6, 0.8), name="Toilet%d" % (i + 1))
        r.prop("paper_roll", (x + 0.42, 0.62, 0.7), 90, shadow=None)
    r.prop("stall_door", (0.12, 0, 1.5), 0, solid=None, shadow=None, name="BusyDoor")
    r.block(1.0, 0.12, (0.61, 1.5))
    r.prop("stall_door", (1.18, 0, 1.5), -105, shadow=None, name="OpenDoor")
    r.prop("stall_door", (2.24, 0, 1.5), 0, shadow=None, name="ShutDoor")
    r.block(1.0, 0.12, (2.73, 1.5))
    r.cube("Plank", (1.16, 0.13, 0.03), (2.73, 0.58, 1.545), "madeira_clara", 0, roll=24)
    r.cube("Plank", (1.16, 0.13, 0.03), (2.73, 0.58, 1.565), "madeira_clara", 0, roll=-24)
    r.scene.node("Busy", r.people, transform=placed((0.61, 0, 0.5)),
                 script=r.scene.res("res://levels/lobby/patron.gd", "Script"), tag='"3G"', activity="2",
                 seated="false", seat_lift="0", solid="false")
    # Pias e espelhos na parede da esquerda.
    for i in range(3):
        z = 2.35 + 0.82 * i
        r.prop("sink", (0.26, 0, z), 90, solid=(0.66, 0.5))
        r.prop("mirror", (0.05, 1.42, z), 90, shadow=None)
        r.prop("tube_lamp_cold", (0.1, 1.98, z), 90, (0.55, 1, 1), shadow=None)
    r.prop("towels", (0.06, 1.2, 4.62), 90, shadow=None)
    # Chuveiros abertos no canto da frente; um está sempre ocupado.
    r.cube("Curb", (0.1, 0.1, 1.55), (1.75, 0, 5.72), "azulejo")
    r.cube("Curb", (1.8, 0.1, 0.1), (0.9, 0, 4.94), "azulejo")
    for i in range(2):
        z = 5.4 + 0.72 * i
        r.prop("shower", (0.12, 0, z), 90, solid=(0.3, 0.3), shadow=None, name="Shower%d" % (i + 1))
    bather = r.patron("4F", "TALK", (0.5, 0, 5.4), 90, name="Bather")
    r.prop("newspaper", (0.61, 0.72, 0.98), 180, shadow=None, pitch=-25)
    r.scene.node("Gag", script=r.scene.res("res://levels/base/washroom_gag.gd", "Script"),
                 paths=("pipes", "bather", "shower", "busy_door", "sitter", "flush", "knock"),
                 pipes="[%s]" % ", ".join('NodePath("../Look/%s")' % p for p in ("Pipe", "Pipe2", "Pipe3", "Pipe4")),
                 bather='NodePath("../%s")' % bather, shower='NodePath("../Look/Shower1")',
                 busy_door='NodePath("../Look/BusyDoor")', sitter='NodePath("../People/Busy")',
                 flush='NodePath("../Spots/Flush")', knock='NodePath("../Spots/Knock")')
    r.spot("Flush", (1.67, 1.75), "DESCARGA", ["Look/Toilet2"], for_guests="true", reach=0.95, prompt_height=1.5)
    r.spot("Knock", (0.61, 2.0), "BATER", ["Look/BusyDoor"], for_guests="true", reach=0.95, prompt_height=1.9)
    r.prop("drain", (0.95, 0.005, 5.75), 0, shadow=None)
    r.prop("bench", (3.7, 0, 3.95), 90, solid=(1.85, 0.36))
    r.prop("washer", (6.72, 0, 0.42), 0, solid=(0.74, 0.7))
    r.prop("washer", (6.72, 0.9, 0.42), 0, solid=None, shadow=None)
    r.prop("laundry", (6.7, 0, 1.25), 0, solid=(0.5, 0.5))
    r.prop("wet_sign", (5.5, 0, 5.75), 30, solid=(0.4, 0.4))
    r.prop("mop", (6.75, 0, 2.2), 200, solid=(0.4, 0.4))
    r.pipes("N", [(0.0, 3.3)], 2.05, 0.14)
    r.pipes("W", [(0.0, 2.2), (2.2, 4.3), (4.3, 6.5)], 2.05, 0.14)
    for at, tint, energy, reach in (((1.6, 2.2, 1.6), COLD, 1.9, 4.4), ((1.2, 1.9, 3.3), COLD, 1.7, 3.6),
                                    ((1.4, 2.2, 5.7), COLD, 1.4, 3.6), ((5.2, 2.6, 3.4), COLD, 1.6, 5.0)):
        r.lamp(at, tint, energy, reach)
    r.save()


def training():
    x0, z0, w, d = PLAN["training"]
    r = Room("training", (x0, z0), w, d, "parede_treino", [("W", TRAIN_Z - z0)],
             floor={"tint": (0.35, 0.343, 0.345), "grain": 0.8})
    # Estande: quatro raias viradas para a parede do fundo.
    lanes = (1.35, 3.6, 5.85, 8.1)
    r.cube("Backstop", (w, 1.9, 0.12), (w / 2, 0, 0.06), "borracha")
    aims = []
    stand = r.scene.node("Range", script=r.scene.res("res://levels/base/shooting_range.gd", "Script"),
                         paths=("targets", "hits_text", "time_text", "best_text"), zone="Rect2(0, 6.4, %s, 1.6)" % num(w),
                         targets="[%s]" % ", ".join('NodePath("Target%d")' % (i + 1) for i in range(4)),
                         **{k: 'NodePath("../Look/%s")' % n for k, n in
                            (("hits_text", "Hits"), ("time_text", "Time"), ("best_text", "Best"))})
    card = r.scene.sub("card", "BoxShape3D", size=vec(0.62, 1.3, 0.14))
    for i, x in enumerate(lanes):
        z = 1.1 + (0, 0.9, 0.35, 1.3)[i]
        r.prop("range_counter", (x, 0, 6.2), 0, (1.12, 0.72, 1), shadow=(2.1, 0.55), name="Counter%d" % (i + 1))
        r.marks.text(str(i + 1), x, 4.85, 0.62)
        aim = r.scene.node("Target%d" % (i + 1), stand, "StaticBody3D", transform=placed((x, 0, z)),
                           script=r.scene.res("res://levels/base/range_target.gd", "Script"), collision_layer="2",
                           collision_mask="0", **({"swing": "0.62", "period": str(260 + 60 * i)} if i in (1, 3) else {}))
        r.scene.node("Shape", aim, "CollisionShape3D", transform=placed((0, 0.75, 0)), shape=card)
        r.scene.node("Damageable", aim, "Node", max_health="1000000.0",
                     script=r.scene.res("res://systems/combat/damageable.gd", "Script"))
        r.scene.node("Foot", aim, instance=PROPS + "target_base.glb")
        r.scene.node("Board", aim, instance=PROPS + "target.glb", transform=placed((0, 0.12, 0)))
        r.shade((0.9, 0.3), (x, 0, z), 0, 0.12, 0.5)
        aims.append(aim)
        if i in (1, 3):
            r.cube("Track", (2.0, 0.03, 0.12), (x, 0, z), "ferro")
        if i:
            r.marks.line([((lanes[i - 1] + x) / 2, 0.3), ((lanes[i - 1] + x) / 2, 5.9)], 0.07)
    # Mais baixo que a linha do tiro: barra o corpo, não a bala.
    r.block(w, 0.4, (w / 2, 6.15), 0, 0.42)
    r.prop("sandbags", (2.45, 0, 0.55), 0, solid=(1.6, 0.4))
    r.prop("sandbags", (7.0, 0, 0.55), 0, solid=(1.6, 0.4))
    r.prop("ear_muffs", (4.2, 0.6, 6.2), 20, 1.4, shadow=None)
    r.prop(GOODS % "ammo", (6.5, 0.6, 6.15), 0, 1.3, shadow=None)
    r.prop(GUNS % "pistol", (8.6, 0.64, 6.2), 70, 1.4, roll=90, shadow=None)
    r.prop("scoreboard", (0.06, 1.45, 3.1), 90, shadow=None)
    for i, (words, name) in enumerate((("ACERTOS", "Hits"), ("TEMPO", "Time"), ("RECORDE", "Best"))):
        y = 1.45 + 0.28 - 0.28 * i
        r.label(words, (0.16, y, 4.18), 90, 0.17, (0.8, 0.78, 0.72), name="Word%d" % (i + 1),
                horizontal_alignment="0")
        r.label("0", (0.16, y, 1.98), 90, 0.25, (1.0, 0.84, 0.6), name=name, horizontal_alignment="2")
    r.marks.hatch(0.1, 7.98, w - 0.2, 0.2)
    r.marks.text("ESTANDE", 6.3, 7.25, 0.5)
    r.marks.text("ACADEMIA", 1.95, 10.75, 0.4)
    # Academia: saco, supino e halteres num tablado de borracha.
    r.cube("Mat", (4.6, 0.02, 3.0), (6.3, 0, 11.0), "borracha")
    r.prop("bag_stand", (4.95, 0, 10.6), 0, solid=(0.5, 0.9), shadow=(0.9, 1.2))
    bag = r.prop("bag", (4.85, 2.0, 10.5), 0, shadow=None, name="Bag")
    r.block(0.5, 0.5, (4.85, 10.5))
    r.prop("bench_press", (7.6, 0, 11.3), 0, solid=(1.3, 1.5))
    r.prop("dumbbells", (0.36, 0, 11.6), 90, solid=(1.35, 0.5))
    r.prop("bench", (2.6, 0, 12.4), 0, solid=(1.85, 0.36))
    r.spot("Training", (4.85, 11.6), "TREINO", [bag], groups=("base_training",), prompt_height=2.3)
    r.pipes("W", [(4.9, 7.2), (10.8, 13.0)], 2.12, 0.16)
    r.prop("pipe_valve", (0.16, 2.12, 11.9), 90, shadow=None)
    for z in (0.6, 5.4, 7.0, 10.9):
        r.prop("pillar", (-0.02, 0, z), 90, shadow=None)
    r.prop("tube_lamp", (0.12, 1.85, 11.6), 90, shadow=None)
    r.prop("duct", (4.0, 2.18, 0.2), 0, shadow=None)
    r.prop("duct", (6.0, 2.18, 0.2), 0, shadow=None)
    for at, tint, energy, reach in (((2.4, 2.6, 2.2), WHITE, 1.9, 5.0), ((7.0, 2.6, 2.2), WHITE, 1.9, 5.0),
                                    ((4.7, 2.7, 6.9), WARM, 1.5, 5.4), ((6.2, 2.8, 10.6), WARM, 2.1, 5.0),
                                    ((1.6, 2.2, 10.6), WARM, 1.4, 4.2)):
        r.lamp(at, tint, energy, reach)
    r.save()


def exit_room():
    x0, z0, w, d = PLAN["exit"]
    r = Room("exit", (x0, z0), w, d, "parede_saida", [("S", BAR_X - x0)],
             floor={"tint": (0.345, 0.345, 0.355), "walk_a": (4.2, 0.6, 2.6, 7.4), "grain": 0.85})
    mid = BAR_X - x0
    frame = r.prop("elevator", (mid, 0, 0.2), 0, solid=(5.0, 1.0), shadow=(4.9, 0.9))
    r.prop("elevator_cage", (mid, 0, -0.12), 0, shadow=None)
    r.cube("Shaft", (3.9, 2.5, 0.06), (mid, 0, -0.17), "preto")
    door = r.scene.node("Door", r.look, transform=placed((mid, 0, 0.58)),
                        script=r.scene.res("res://levels/base/base_door.gd", "Script"), slide="1.5", reach="3.2")
    r.scene.node("Left", door, instance=PROPS + "elevator_door.glb", transform=placed((-0.975, 0.02, 0)))
    r.scene.node("Right", door, instance=PROPS + "elevator_door.glb",
                 transform=placed((0.975, 0.02, 0), 0, (-1, 1, 1)))
    r.prop("call_panel", (mid + 2.75, 0, 1.0), 0, solid=(0.4, 0.3))
    r.spot("Exit", (mid, 1.9), "MISSÃO", [frame], groups=("base_exit",), reach=2.0, prompt_height=3.3)
    r.marks.hatch(mid - 2.45, 0.8, 4.9, 0.3)
    r.marks.hatch(mid - 2.45, 2.7, 4.9, 0.3)
    r.marks.text("SUBSOLO", mid, 4.2, 0.62)
    r.marks.arrow(mid, 5.4, (0, -1), 1.0)
    # Quadro de missões e mochilas prontas.
    r.prop("mission_board", (0.06, 1.42, 2.5), 90, shadow=None)
    for i in range(5):
        r.prop("backpack", (0.1, 1.15, 4.7 + 0.66 * i), 90, 1.15, shadow=None)
        r.label(str(i + 1), (0.04, 1.86, 4.7 + 0.66 * i), 90, 0.22, (0.86, 0.84, 0.78), name="Hook%d" % (i + 1))
    r.prop("war_table", (2.35, 0, 4.9), 90, solid=(2.35, 1.4))
    r.prop("weapon_rack", (1.35, 1.15, 0.06), 0, 1.0, shadow=None)
    for i, gun in enumerate(("assault_rifle", "sniper_rifle", "assault_rifle")):
        r.prop(GUNS % gun, (0.62 + 0.72 * i, 1.12, 0.24), 0, 1.45, roll=90, shadow=None, name="Gun%d" % (i + 1))
    r.prop("shelf", (9.55, 0, 0.36), 0, (1.25, 1, 1), solid=(2.0, 0.5))
    for x, y, piece, scale in ((9.0, 0.18, "ammo_box", 0.95), (9.9, 0.18, "ammo_box", 0.95), (9.1, 0.78, "ammo_box", 0.9),
                               (10.0, 0.78, "helmet", 1.1), (9.0, 1.38, "helmet", 1.1), (9.55, 1.38, "helmet", 1.1),
                               (10.1, 1.38, "ammo_box", 0.8)):
        r.prop(piece, (x, y, 0.36), 0, scale, shadow=None)
    r.prop("gas_rack", (10.45, 0, 2.5), -90, solid=(1.25, 0.45))
    r.prop("crate", (9.7, 0, 5.0), 90, solid=(1.3, 0.64))
    r.prop("crate", (9.7, 0.48, 5.05), 84, 0.92, shadow=None)
    r.prop("crate", (8.9, 0, 6.6), 12, solid=(1.3, 0.64))
    r.prop("ammo_box", (10.2, 0, 6.4), 30, solid=(0.66, 0.44))
    r.prop("ammo_box", (10.15, 0.4, 6.4), 12, 0.9, shadow=None)
    r.pipes("N", [(-0.2, 2.9), (8.3, 11.2)], 2.1, 0.16)
    r.pipes("W", [(0.1, 8.0)], 2.14, 0.16)
    r.prop("pipe_valve", (8.75, 2.1, 0.16), 0, shadow=None)
    for z in (0.75, 4.15, 7.85):
        r.prop("pillar", (-0.02, 0, z), 90, shadow=None)
    for at, tint, energy, reach in (((mid, 2.5, 1.7), COLD, 2.4, 5.0), ((1.8, 2.4, 1.9), COLD, 1.6, 4.2),
                                    ((2.2, 2.2, 5.2), WARM, 1.7, 4.0), ((9.3, 2.4, 2.4), COLD, 1.7, 4.4),
                                    ((6.8, 2.8, 5.9), COLD, 1.3, 5.0)):
        r.lamp(at, tint, energy, reach)
    r.save()


ROOMS = {"bar": bar, "hall": hall, "dorm": dorm, "washroom": washroom, "training": training, "exit": exit_room}


# ---------- a casa inteira ----------


def quads(path, rects, y, material):
    """Um .glb só de retângulos deitados, para a rocha."""
    pos, idx = [], []
    for a, b, c, e in rects:
        k = len(pos)
        pos += [(a, y, b), (c, y, b), (c, y, e), (a, y, e)]
        idx += [k, k + 2, k + 1, k, k + 3, k + 2]
    blob = b"".join(struct.pack("<3f", *p) for p in pos)
    normals = struct.pack("<3f", 0, 1, 0) * len(pos)
    faces = b"".join(struct.pack("<I", i) for i in idx)
    data = blob + normals + faces
    low = [min(p[i] for p in pos) for i in range(3)]
    high = [max(p[i] for p in pos) for i in range(3)]
    n = len(blob)
    head = {
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "rock"}],
        "materials": [{"name": material, "pbrMetallicRoughness": {"baseColorFactor": [0.02, 0.02, 0.02, 1]}}],
        "meshes": [{"name": "rock", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2,
                                                    "material": 0}]}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": low, "max": high},
            {"bufferView": 1, "componentType": 5126, "count": len(pos), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5125, "count": len(idx), "type": "SCALAR"}],
        "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": n},
                        {"buffer": 0, "byteOffset": n, "byteLength": n},
                        {"buffer": 0, "byteOffset": 2 * n, "byteLength": len(faces)}],
        "buffers": [{"byteLength": len(data)}],
    }
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(data)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(data), b"BIN\0") + data)


def minus(area, holes):
    """Retângulos que sobram de `area` depois de tirar `holes`. Todos como (x0, z0, x1, z1)."""
    left = [area]
    for h in holes:
        cut = []
        for a in left:
            if h[0] >= a[2] or h[2] <= a[0] or h[1] >= a[3] or h[3] <= a[1]:
                cut.append(a)
                continue
            if h[1] > a[1]:
                cut.append((a[0], a[1], a[2], h[1]))
            if h[3] < a[3]:
                cut.append((a[0], h[3], a[2], a[3]))
            low, high = max(a[1], h[1]), min(a[3], h[3])
            if h[0] > a[0]:
                cut.append((a[0], low, h[0], high))
            if h[2] < a[2]:
                cut.append((h[2], low, a[2], high))
        left = cut
    return left


def passages():
    """(x0, z0, x1, z1) de cada passagem, do chão de uma sala ao da outra, e se corre ao longo de z."""
    half = DOOR / 2
    top = {k: v[1] for k, v in PLAN.items()}
    low = {k: v[1] + v[3] for k, v in PLAN.items()}
    side = {k: v[0] + v[2] for k, v in PLAN.items()}
    return {
        "BarPassage": (BAR_X - half, low["hall"], BAR_X + half, top["bar"], True),
        "ExitPassage": (BAR_X - half, low["exit"], BAR_X + half, top["hall"], True),
        "DormPassage": (DORM_X - half, low["hall"], DORM_X + half, top["dorm"], True),
        "WashPassage": (WASH_X - half, low["dorm"], WASH_X + half, top["washroom"], True),
        "TrainPassage": (side["hall"], TRAIN_Z - half, PLAN["training"][0], TRAIN_Z + half, False),
    }


def service(s):
    """O que corre pela rocha em volta das salas: canos de uma sala à outra e lâmpadas de serviço."""
    root = s.node("Service")
    cube = s.sub("cube", "BoxMesh")
    top = NEAR - 0.02

    def block(size, at, material, yaw=0.0):
        s.node("Block", root, "MeshInstance3D", mesh=cube, transform=placed((at[0], at[1] + size[1] / 2, at[2]), yaw, size),
               surface_material_override__0=s.res("res://levels/surface/bunker/%s.tres" % material, "ShaderMaterial"))

    def run(points, thick):
        """Cano deitado pelos pontos (x, z), com caixa nas quinas e apoio de concreto a cada 3 m."""
        y = top + 0.14 + thick
        for i, ((ax, az), (bx, bz)) in enumerate(zip(points, points[1:])):
            long, turn = abs(bx - ax) + abs(bz - az), 0 if az == bz else 90
            k = thick / 0.08
            s.node("Pipe", root, instance=PROPS + "pipe.glb",
                   transform=placed(((ax + bx) / 2, y, (az + bz) / 2), turn, (long, k, k)))
            for j in range(max(int(long / 3.0), 1)):
                t = (j + 0.5) / max(int(long / 3.0), 1)
                x, z = ax + (bx - ax) * t, az + (bz - az) * t
                block((0.34, 0.16 + thick * 0.6, thick * 3.4), (x, top, z), "concreto", turn)
            if i:
                block((thick * 3.2, thick * 2.6 + 0.1, thick * 3.2), (ax, top + 0.06, az), "aco")

    side, floor_z, wall = 10.7, 8.6, PLAN["training"][1] + PLAN["training"][3] + THICK
    west = PLAN["washroom"][0] + PLAN["washroom"][2] + THICK
    run([(west, floor_z), (side, floor_z), (side, wall)], 0.2)
    run([(west, floor_z + 0.75), (side + 0.75, floor_z + 0.75), (side + 0.75, wall)], 0.1)
    run([(-11.0, PLAN["hall"][1] + PLAN["hall"][3] + THICK), (-11.0, floor_z)], 0.14)
    run([(PLAN["exit"][0] - THICK, -27.0), (-20.4, -27.0), (-20.4, -9.6), (-20.4, PLAN["dorm"][1] - THICK)], 0.2)
    run([(PLAN["exit"][0] + PLAN["exit"][2] + THICK, -28.6), (8.6, -28.6), (8.6, PLAN["training"][1] - THICK)], 0.14)
    for x, z, turn in ((-3.2, floor_z, 0), (side, -1.4, 90), (-20.4, -15.0, 90)):
        s.node("Valve", root, instance=PROPS + "pipe_valve.glb",
               transform=placed((x, top + 0.34, z), turn, 2.7, pitch=-90))
    for x, z in ((-6.4, 10.3), (4.2, 10.3), (12.4, 4.0), (12.4, -5.5), (-11.9, 3.2), (-16.5, -23.0), (3.2, -26.4),
                 (-21.8, -11.0)):
        block((0.42, 0.1, 0.42), (x, top, z), "concreto")
        block((0.09, 0.62, 0.09), (x, top + 0.1, z), "ferro")
        s.node("Beacon", root, instance=PROPS + "cage_lamp.glb", transform=placed((x, top + 0.74, z), 0, 1.25, pitch=-90))
        s.node("BeaconLight", root, "OmniLight3D", transform=placed((x, 1.75, z)), light_color=color(WARM),
               light_energy="2.4", light_specular="0.3", omni_range="4.2", omni_attenuation="1.2", light_cull_mask="4")


def base():
    s = Scene("HomeBase", "res://levels/base/home_base.gd")
    for key, (x, z, _w, _d) in PLAN.items():
        if os.path.exists(os.path.join(HOME, "rooms", key + ".tscn")):
            s.node(key.capitalize(), instance="res://levels/base/rooms/%s.tscn" % key, transform=placed((x, 0, z)))
    # Vem de trás e recorta só quem joga: ver HomeBase.SCENERY.
    s.node("AgentLight", kind="DirectionalLight3D", transform=placed((0, 0, 0), 220, pitch=-38),
           light_color=color((0.86, 0.9, 1.0)), light_energy="3", light_specular="0.6", light_cull_mask="1",
           shadow_enabled="false")
    cube = s.sub("cube", "BoxMesh")
    steel = s.res("res://levels/surface/bunker/aco.tres", "ShaderMaterial")
    side = s.res("res://levels/surface/bunker/aco_parede.tres", "ShaderMaterial")
    holes = [(x - THICK, z - THICK, x + w + THICK, z + d + THICK) for x, z, w, d in PLAN.values()]
    for name, (a, b, c, e, along) in passages().items():
        holes.append((a, b, c, e))
        body = s.node(name, kind="StaticBody3D", transform=placed(((a + c) / 2, 0, (b + e) / 2)))
        w, d = c - a, e - b
        s.node("Floor", body, "MeshInstance3D", transform=placed((0, -0.02, 0), 0, (w, 0.04, d)), mesh=cube,
               surface_material_override__0=steel)
        shape = s.sub("g_%d_%d" % (w * 100, d * 100), "BoxShape3D", size=vec(w, 1, d))
        s.node("Ground", body, "CollisionShape3D", transform=placed((0, -0.5, 0)), shape=shape)
        long = d if along else w
        wall = s.sub("w_%d" % (long * 100), "BoxShape3D",
                     size=vec(0.4, 3, long) if along else vec(long, 3, 0.4))
        for sign in (-1, 1):
            out = sign * (DOOR / 2 + 0.2)
            at = (out, 1.5, 0) if along else (0, 1.5, out)
            s.node("Side", body, "CollisionShape3D", transform=placed(at), shape=wall)
            thin = sign * (DOOR / 2 - 0.06)
            s.node("Curb", body, "MeshInstance3D",
                   transform=placed((thin, NEAR / 2, 0) if along else (0, NEAR / 2, thin), 0,
                                    (0.12, NEAR, long) if along else (long, NEAR, 0.12)), mesh=cube,
                   surface_material_override__0=side)
    quads(os.path.join(HOME, "props", "rock.glb"), minus((-60, -66, 52, 46), holes), NEAR - 0.02, "rocha")
    s.node("Rock", instance=PROPS + "rock.glb")
    service(s)
    path = os.path.join(HOME, "base.tscn")
    s.save(path)
    body = open(path, encoding="utf-8").read().replace("surface_material_override__0", "surface_material_override/0")
    open(path, "w", encoding="utf-8", newline="\n").write(body)
    print("BASE", len(s.nodes), "nos")


for wanted in [a for a in sys.argv[1:] if a in ROOMS] or ROOMS:
    if wanted in ROOMS:
        ROOMS[wanted]()
base()
