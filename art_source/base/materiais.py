"""Materiais da base: um .tres por nome, e a troca deles nas peças importadas.

    python art_source/base/materiais.py            escreve os .tres e ajusta as texturas
    python art_source/base/materiais.py pecas      liga os materiais nas peças já importadas

As cores são em luz linear (o que a câmera mede); aqui viram sRGB, que é como o Godot guarda.
"""

import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HOME = os.path.join(ROOT, "levels", "surface", "bunker")
RES = "res://levels/surface/bunker/"
# Luz média de cada textura, medida nos pixels.
MEAN = {
    "concrete_floor_worn_001": 0.0933, "concrete_wall_008": 0.2368, "metal_plate_02": 0.0718,
    "painted_concrete_02": 0.0867, "painted_metal_shutter": 0.2284, "wood_floor": 0.1401,
    "herringbone_parquet": 0.1923, "floor_tiles_06": 0.1781, "large_floor_tiles_02": 0.1848,
    "fabric_leather_01": 0.1213, "rough_linen": 0.3977, "rounded_square_tiled_wall": 0.2006,
    "velour_velvet": 0.1498, "quatrefoil_jacquard_fabric": 0.0897, "dark_rock": 0.0128,
}
STEEL, PAINT, WOOD, SKIN, CLOTH = (
    "metal_plate_02", "painted_concrete_02", "wood_floor", "fabric_leather_01", "rough_linen")
FLOOR, TILES, SHUTTER, VELVET, WEAVE = (
    "concrete_floor_worn_001", "rounded_square_tiled_wall", "painted_metal_shutter", "velour_velvet",
    "quatrefoil_jacquard_fabric")

# nome: (textura, cor, o resto dos ajustes do shader)
SOLID = {
    "aco": (STEEL, (0.095, 0.095, 0.108), dict(tile=1.6, grain=0.55, depth=0.7, rough=0.5, metal=0.15, shine=0.5,
                                               worn=0.3)),
    "aco_claro": (STEEL, (0.21, 0.21, 0.225), dict(tile=1.6, grain=0.45, depth=0.6, rough=0.42, metal=0.2, shine=0.55,
                                                   worn=0.35)),
    "aco_parede": (STEEL, (0.085, 0.084, 0.095), dict(tile=1.6, grain=0.55, depth=0.7, rough=0.55, metal=0.1,
                                                      shine=0.45, worn=0.3, cut=1.0)),
    "ferro": (STEEL, (0.026, 0.026, 0.03), dict(tile=1.2, grain=0.5, depth=0.5, rough=0.5, shine=0.5, worn=0.12)),
    # Batente e folha de porta: os mesmos dois aços, que furam na frente do agente.
    "aco_claro_parede": (STEEL, (0.21, 0.21, 0.225), dict(tile=1.6, grain=0.45, depth=0.6, rough=0.42, metal=0.2,
                                                          shine=0.55, worn=0.35, cut=1.0)),
    "ferro_parede": (STEEL, (0.026, 0.026, 0.03), dict(tile=1.2, grain=0.5, depth=0.5, rough=0.5, shine=0.5,
                                                       worn=0.12, cut=1.0)),
    "chapa": (STEEL, (0.082, 0.09, 0.064), dict(tile=1.7, grain=0.5, depth=0.6, rough=0.58, worn=0.45)),
    "concreto": (FLOOR, (0.15, 0.146, 0.148), dict(tile=2.0, grain=1.2, rough=0.88, shine=0.3)),
    "madeira": (WOOD, (0.062, 0.036, 0.029), dict(tile=1.6, grain=1.0, own_color=0.25, rough=0.42, shine=0.5,
                                                  dirt=0.25, foot=0.3)),
    "madeira_clara": (WOOD, (0.2, 0.125, 0.077), dict(tile=1.5, grain=1.0, own_color=0.5, rough=0.62, dirt=0.35)),
    "latao": (PAINT, (0.42, 0.285, 0.12), dict(tile=1.0, grain=0.4, depth=0.3, rough=0.28, metal=0.35, shine=0.8,
                                               dirt=0.3, foot=0.0)),
    "couro": (SKIN, (0.17, 0.014, 0.024), dict(tile=0.8, grain=0.55, depth=1.1, rough=0.42, shine=0.55, dirt=0.2)),
    "couro_preto": (SKIN, (0.03, 0.028, 0.033), dict(tile=0.7, grain=0.5, depth=1.0, rough=0.5, shine=0.5, dirt=0.2,
                                                     foot=0.2)),
    "veludo": (VELVET, (0.11, 0.006, 0.014), dict(tile=0.9, grain=0.8, depth=1.0, rough=0.9, shine=0.2, dirt=0.15,
                                                 foot=0.35)),
    "la": (CLOTH, (0.1, 0.098, 0.104), dict(tile=0.6, grain=0.9, depth=1.2, rough=0.95, shine=0.1, dirt=0.25)),
    "lencol": (CLOTH, (0.42, 0.405, 0.375), dict(tile=0.9, grain=0.35, depth=0.6, rough=0.95, shine=0.1, dirt=0.3)),
    "borracha": (PAINT, (0.016, 0.016, 0.019), dict(tile=1.0, grain=0.6, depth=0.5, rough=0.7)),
    "louca": (PAINT, (0.56, 0.56, 0.545), dict(tile=1.4, grain=0.12, depth=0.15, rough=0.16, shine=0.65, dirt=0.22,
                                               foot=0.35)),
    "pedra": (PAINT, (0.036, 0.034, 0.04), dict(tile=1.3, grain=1.6, depth=0.2, rough=0.34, shine=0.55, dirt=0.1,
                                                foot=0.0)),
    "papel": (PAINT, (0.5, 0.45, 0.35), dict(tile=0.8, grain=0.5, depth=0.2, rough=0.95, shine=0.1, foot=0.0)),
    "tinta_branca": (PAINT, (0.42, 0.405, 0.375), dict(tile=0.9, grain=0.6, depth=0.4, rough=0.7, worn=-0.0,
                                                       dirt=0.6)),
    "preto": (PAINT, (0.006, 0.006, 0.008), dict(tile=1.0, grain=0.4, depth=0.3, rough=0.6, dirt=0.0)),
    "feltro": (CLOTH, (0.065, 0.026, 0.115), dict(tile=0.5, grain=0.6, depth=0.7, rough=1.0, shine=0.05, dirt=0.1,
                                                foot=0.0)),
    "persiana": (SHUTTER, (0.12, 0.12, 0.13), dict(tile=2.2, grain=1.3, depth=1.4, rough=0.5, metal=0.1, shine=0.5,
                                                   dirt=0.6, foot=0.3)),
    "cano": (STEEL, (0.15, 0.118, 0.095), dict(tile=1.1, grain=0.7, own_color=0.35, depth=0.8, rough=0.48, metal=0.2,
                                               shine=0.5, worn=0.45, cut=1.0)),
    "agua": (PAINT, (0.09, 0.105, 0.11), dict(tile=1.0, grain=0.1, depth=0.1, rough=0.06, shine=0.8, dirt=0.0,
                                              foot=0.0)),
    "espelho": (PAINT, (0.27, 0.29, 0.305), dict(tile=1.5, grain=0.5, depth=0.05, rough=0.08, metal=0.3, shine=0.9,
                                                 dirt=0.7, foot=0.0)),
    # 40 pastilhas por volta da textura: em 6 m, cada uma tem 15 cm.
    "azulejo": (TILES, (0.4, 0.41, 0.395), dict(tile=6.0, grain=0.4, depth=1.0, rough=0.28, shine=0.55, dirt=0.5,
                                                cut=1.0)),
    "painel": (WEAVE, (0.035, 0.012, 0.04), dict(tile=1.1, grain=0.9, depth=1.0, rough=0.85, shine=0.2, dirt=0.2,
                                                 cut=1.0)),
    "lambri": (WOOD, (0.05, 0.03, 0.028), dict(tile=1.5, grain=1.0, own_color=0.25, rough=0.38, shine=0.55, dirt=0.3,
                                               foot=0.45, cut=1.0, turned=True)),
    "tabua": (WOOD, (0.115, 0.062, 0.043), dict(tile=2.0, grain=1.1, own_color=0.4, rough=0.45, shine=0.5, dirt=0.35,
                                                foot=0.0)),
    # Garrafas: vidro cheio, que acende com a luz de trás da prateleira.
    "garrafa_ambar": (PAINT, (0.2, 0.062, 0.01), dict(tile=0.6, grain=0.2, depth=0.0, rough=0.12, shine=0.9, dirt=0.0,
                                                       foot=0.0, glow=0.2)),
    "garrafa_vinho": (PAINT, (0.11, 0.004, 0.014), dict(tile=0.6, grain=0.2, depth=0.0, rough=0.12, shine=0.9, dirt=0.0,
                                                       foot=0.0, glow=0.2)),
    "garrafa_roxa": (PAINT, (0.08, 0.022, 0.17), dict(tile=0.6, grain=0.2, depth=0.0, rough=0.12, shine=0.9, dirt=0.0,
                                                     foot=0.0, glow=0.2)),
    "garrafa_verde": (PAINT, (0.016, 0.055, 0.024), dict(tile=0.6, grain=0.2, depth=0.0, rough=0.12, shine=0.9, dirt=0.0,
                                                      foot=0.0, glow=0.2)),
    "garrafa_clara": (PAINT, (0.25, 0.25, 0.225), dict(tile=0.6, grain=0.15, depth=0.0, rough=0.1, shine=0.9, dirt=0.0,
                                                      foot=0.0, glow=0.2)),
    "rocha": ("dark_rock", (0.017, 0.0165, 0.019), dict(tile=5.0, grain=1.1, depth=1.6, rough=1.0, shine=0.12, dirt=0.3,
                                                       foot=0.0)),
}
# O que reflete o céu de lâmpadas (`levels/surface/reflexos.tres`): metal, vidro, louça e água. O resto é
# fosco, senão clareia conforme o lugar da tela.
MIRROR = {"latao", "louca", "agua", "espelho", "aco", "aco_claro", "aco_claro_parede", "ferro", "ferro_parede"}
MIRROR |= {n for n in SOLID if n.startswith("garrafa")}
LIGHT = {
    "luz_quente": ((1.0, 0.72, 0.4), 1.25), "luz_fria": ((0.8, 0.9, 1.0), 1.15), "luz_vermelha": ((1.0, 0.06, 0.1), 1.2),
    "luz_abajur": ((1.0, 0.13, 0.06), 1.0),
    "luz_fundo": ((1.0, 0.5, 0.18), 1.2), "luz_roxa": ((0.5, 0.2, 1.0), 1.2),
    "tela": ((0.93, 0.78, 0.52), 0.62),
}
# Luz presa em parede ou batente, que pode ficar na frente de alguém e por isso fura.
CUT_LIGHT = {"luz_quente", "luz_fria"}
# Barra pintada de cada sala.
WALLS = {
    "parede_salao": (0.05, 0.047, 0.052), "parede_dormitorio": (0.052, 0.056, 0.04),
    "parede_treino": (0.06, 0.05, 0.042), "parede_saida": (0.038, 0.043, 0.05), "parede_bar": (0.04, 0.022, 0.042),
}
# Peças que não entram no mapa de sombra: a sombra delas nunca aparece (ver FLAT, em planta.py).
QUIET = {"blackboard", "cage_lamp", "door_leaf", "drain", "ear_muffs", "elevator_cage", "elevator_door", "helmet",
         "mirror", "newspaper", "paper_roll", "photo_frame", "pipe_clamp", "poster_frame", "register", "rock",
         "stage_curtain", "stage_front", "stage_side", "target_base", "toilet", "tube_lamp_cold", "tumbler",
         "wainscot"}
STATUES = {
    "bronze": (0.36, 0.19, 0.085),
}


def srgb(v):
    return 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055


def value(v):
    if isinstance(v, tuple):
        return "Color(%s, 1)" % ", ".join("%.4g" % srgb(c) for c in v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return 'ExtResource("%s")' % v
    return repr(float(v))


def write(name, shader, textures, params):
    lines = ['[gd_resource type="ShaderMaterial" format=3]', ""]
    lines.append('[ext_resource type="Shader" path="%s%s.gdshader" id="shader"]' % (RES, shader))
    for key, path in textures.items():
        lines.append('[ext_resource type="Texture2D" path="%s%s.jpg" id="%s"]' % (RES, path, key))
    lines += ["", "[resource]", 'resource_name = "%s"' % name, 'shader = ExtResource("shader")']
    for key in textures:
        lines.append('shader_parameter/%s = ExtResource("%s")' % (key, key))
    for key, v in params.items():
        lines.append("shader_parameter/%s = %s" % (key, value(v)))
    path = os.path.join(HOME, name + ".tres")
    keep = ""
    if os.path.exists(path):
        found = re.search(r'uid="[^"]+"', open(path, encoding="utf-8").readline())
        keep = found.group(0) if found else ""
    if keep:
        lines[0] = '[gd_resource type="ShaderMaterial" format=3 %s]' % keep
    with open(path, "w", encoding="utf-8", newline="\n") as out:
        out.write("\n".join(lines) + "\n")


def materials():
    stain = "dirty_concrete_cor"
    for name, (skin, tint, params) in SOLID.items():
        textures = {"skin": skin + "_cor", "relief": skin + "_relevo", "stain": stain}
        mirror = 1.0 if name in MIRROR else 0.0
        # Quem nunca fura na frente do agente vai no shader sem descarte, que é mais barato.
        kind = "solido" if params.get("cut") else "solido_firme"
        write(name, kind, textures, {"tint": tint, "mean": MEAN[skin], **params, "mirror": mirror})
    for name, (tint, power) in LIGHT.items():
        shelf = {"shelf_low": 0.92, "shelf_step": 0.41} if name == "luz_fundo" else {}
        cut = 1.0 if name in CUT_LIGHT else 0.0
        write(name, "luz", {}, {"tint": tint, "power": power, "cut": cut, **shelf})
    for name, coat in WALLS.items():
        textures = {"skin": "concrete_wall_008_cor", "relief": "concrete_wall_008_relevo", "coat_skin": PAINT + "_cor",
                    "coat_relief": PAINT + "_relevo", "stain": stain}
        write(name, "parede", textures, {"tint": (0.12, 0.115, 0.122), "coat": coat, "cut": 1.0})
    write("parede_azulejo", "parede",
          {**textures, "coat_skin": TILES + "_cor", "coat_relief": TILES + "_relevo"},
          {"tint": (0.12, 0.115, 0.122), "coat": (0.36, 0.37, 0.355), "cut": 1.0, "tiled": True, "coat_height": 1.86,
           "coat_tile": 6.0, "coat_mean": MEAN[TILES], "coat_grain": 0.4})
    for name, metal in STATUES.items():
        write(name, "estatua", {}, {"metal": metal, "won": 1.0})
    write("silhueta", "estatua", {}, {"won": 0.0})


def textures():
    """Textura de cena 3D: comprimida na placa de vídeo e com versões menores para longe."""
    for file in sorted(os.listdir(HOME)):
        if not file.endswith(".jpg.import"):
            continue
        path = os.path.join(HOME, file)
        text = open(path, encoding="utf-8").read()
        fixed = re.sub(r"compress/mode=\d", "compress/mode=2", text)
        fixed = fixed.replace("mipmaps/generate=false", "mipmaps/generate=true")
        fixed = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", fixed)
        if "_relevo" in file:
            fixed = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", fixed)
        if fixed != text:
            open(path, "w", encoding="utf-8", newline="\n").write(fixed)
            print("textura", file)


def masks():
    """A tinta do chão das salas: comprimida com qualidade alta, para a linha fina não borrar."""
    folder = os.path.join(ROOT, "levels", "base", "rooms")
    for file in sorted(os.listdir(folder)):
        if not file.endswith(".png.import"):
            continue
        path = os.path.join(folder, file)
        text = open(path, encoding="utf-8").read()
        fixed = re.sub(r"compress/mode=\d", "compress/mode=2", text)
        fixed = fixed.replace("compress/high_quality=false", "compress/high_quality=true")
        fixed = fixed.replace("mipmaps/generate=false", "mipmaps/generate=true")
        fixed = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", fixed)
        if fixed != text:
            open(path, "w", encoding="utf-8", newline="\n").write(fixed)
            print("tinta", file)


def pieces():
    folder = os.path.join(ROOT, "levels", "base", "props")
    known = set(SOLID) | set(LIGHT) | set(WALLS) | set(STATUES)
    for file in sorted(os.listdir(folder)):
        if not file.endswith(".glb.import"):
            continue
        blob = open(os.path.join(folder, file[:-7]), "rb").read()
        size = int.from_bytes(blob[12:16], "little")
        names = re.findall(r'"name":"([a-z_]+)"', re.search(r'"materials":\[(.*?)\],"meshes"',
                                                            blob[20:20 + size].decode("utf-8"), re.S).group(1))
        missing = [n for n in names if n not in known]
        if missing:
            print("SEM MATERIAL", file, missing)
        # Na mesma ordem e com os mesmos campos que o Godot escreve, para não mudar o arquivo à toa.
        entry = '"%s": {\n"use_external/enabled": true,\n"use_external/fallback_path": "%s",\n"use_external/path": "%s"\n}'
        entries = ",\n".join(entry % (n, RES + n + ".tres", RES + n + ".tres") for n in sorted(names) if n in known)
        block = '"materials": {\n%s\n}' % entries
        if file[:-11] in QUIET:
            nodes = re.findall(r'"mesh":\d+,"name":"([^"]+)"', blob[20:20 + size].decode("utf-8"))
            quiet = ",\n".join('"PATH:%s": {\n"mesh_instance/cast_shadow": 0\n}' % n for n in nodes)
            block += ',\n"nodes": {\n%s\n}' % quiet
        block = "_subresources={\n%s\n}" % block
        path = os.path.join(folder, file)
        text = open(path, encoding="utf-8").read()
        fixed = re.sub(r"_subresources=\{.*?\}\n(?=gltf/)", block + "\n", text, flags=re.S)
        fixed = fixed.replace("meshes/generate_lods=true", "meshes/generate_lods=false")
        if fixed != text:
            open(path, "w", encoding="utf-8", newline="\n").write(fixed)
            print("peca", file, names)


if "pecas" in sys.argv:
    pieces()
    masks()
else:
    materials()
    textures()
