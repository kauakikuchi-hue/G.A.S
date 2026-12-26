"""Materiais das salas da missão, em levels/bunker/surface/, e a troca deles na importação das peças.

    python art_source/bunker/materiais.py          grava os .tres
    python art_source/bunker/materiais.py pecas    liga cada peça de levels/bunker/pieces/ aos .tres

As texturas (Poly Haven) são as da base: levels/surface/bunker/. O nome do material no .glb é o nome
do arquivo; o que não existe aqui vem da base. Ali, material com `cut` fica de fora: ele some em
pontilhado, e na missão nada some.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
HOME = os.path.join(ROOT, "levels", "bunker", "surface")
SHARED = "res://levels/surface/bunker/"
OWN = "res://levels/bunker/surface/"
MEAT = "res://levels/surface/carne.jpg"
COLORS = "res://third_party/kenney_factory/Textures/colormap.png"
STAIN = SHARED + "dirty_concrete_cor.jpg"


def pair(name, color="skin", bump="relief"):
    return {color: SHARED + name + "_cor.jpg", bump: SHARED + name + "_relevo.jpg"}


def srgb(c):
    """Do valor medido em luz (0 a 1) para a cor que o Godot guarda."""
    return tuple(round(12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055, 4) for v in c)


def light(*c):
    """O contrário de srgb: a amostra guardou as cores do kit já como o Godot guarda."""
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


STEEL = pair("metal_plate_02")
FLOOR = {**pair("metal_plate_02", "plate_skin", "plate_relief"), "stain": STAIN, "flesh_skin": MEAT}
KIT = {"colormap": COLORS, **STEEL, "stain": STAIN, "flesh_skin": MEAT}
SOLID = {**STEEL, "stain": STAIN}
# nome: (shader, texturas, números). Cor em tupla de luz; o resto como está.
ALL = {
    "parede": (OWN + "parede", {**pair("concrete_wall_008"), **pair("painted_concrete_02", "coat_skin", "coat_relief"),
                                "stain": STAIN, "flesh_skin": MEAT}, {}),
    "chao_concreto": (OWN + "chao", {**pair("concrete_floor_worn_001"), **FLOOR}, {}),
    "chao_piso": (OWN + "chao", {**pair("large_floor_tiles_02"), **FLOOR},
                  {"mean": 0.1848, "tile": 2.0, "slab": 0.0, "rough_base": 0.55, "grain": 0.35}),
    "chao_chapa": (OWN + "chao", {**pair("metal_plate_02"), **FLOOR},
                   {"mean": 0.0718, "tile": 3.0, "slab": 1.5, "rough_base": 0.6, "grain": 0.6}),
    "tinta_grande": (OWN + "tinta", {"skin": SHARED + "concrete_floor_worn_001_cor.jpg", "stain": STAIN}, {"worn": 1.0}),
    "tinta_fina": (OWN + "tinta", {"skin": SHARED + "concrete_floor_worn_001_cor.jpg", "stain": STAIN}, {"worn": 0.0}),
    # Cores do kit na amostra aprovada em 24/12/2026.
    "peca": (OWN + "peca", KIT, {"body": light(0.36, 0.36, 0.40), "dark": light(0.17, 0.165, 0.185),
                                 "light": light(0.55, 0.545, 0.57), "accent": light(0.47, 0.30, 0.22)}),
    "peca_caixa": (OWN + "peca", KIT, {"body": light(0.36, 0.36, 0.40), "dark": light(0.17, 0.165, 0.185),
                                       "light": light(0.50, 0.44, 0.39), "accent": light(0.40, 0.335, 0.285), "metal": 0.0}),
    "peca_cano": (OWN + "peca", KIT, {"body": light(0.42, 0.40, 0.40), "dark": light(0.40, 0.36, 0.34),
                                      "light": light(0.55, 0.545, 0.57), "accent": light(0.47, 0.30, 0.22)}),
    "aco_sala": (SHARED + "solido", SOLID, {"tint": (0.085, 0.083, 0.094), "mean": 0.0718, "tile": 1.6, "grain": 0.55,
                                            "depth": 0.7, "rough": 0.55, "metal": 0.15, "shine": 0.45, "worn": 0.3}),
    "aco_fundo": (SHARED + "solido", SOLID, {"tint": (0.05, 0.047, 0.054), "mean": 0.0718, "tile": 1.6, "grain": 0.6,
                                             "depth": 0.7, "rough": 0.7, "metal": 0.1, "shine": 0.35, "worn": 0.2}),
    "cano_sala": (SHARED + "solido", SOLID, {"tint": (0.15, 0.118, 0.095), "mean": 0.0718, "tile": 1.1, "grain": 0.7,
                                             "own_color": 0.35, "depth": 0.8, "rough": 0.48, "metal": 0.2, "shine": 0.5,
                                             "worn": 0.45}),
    "peca_arquivo": (SHARED + "solido", {**pair("painted_concrete_02"), "stain": STAIN},
                     {"tint": (0.2, 0.152, 0.118), "mean": 0.0867, "tile": 0.7, "grain": 0.5, "depth": 0.4, "rough": 0.92,
                      "shine": 0.1, "dirt": 0.3, "foot": 0.2, "mirror": 0.0}),
    # Estopa de saco de areia.
    "saco_sala": (SHARED + "solido", {**pair("rough_linen"), "stain": STAIN},
                  {"tint": (0.18, 0.152, 0.108), "mean": 0.3977, "tile": 0.6, "grain": 0.9, "depth": 1.2, "rough": 0.95,
                   "shine": 0.1, "dirt": 0.35, "mirror": 0.0}),
    "tampo_sala": (SHARED + "solido", {**pair("painted_concrete_02"), "stain": STAIN},
                   {"tint": (0.46, 0.465, 0.48), "mean": 0.0867, "tile": 1.6, "grain": 0.35, "depth": 0.2, "rough": 0.35,
                    "shine": 0.5, "dirt": 0.35, "foot": 0.0}),
    "frasco_verde": (SHARED + "solido", {**pair("painted_concrete_02"), "stain": STAIN},
                     {"tint": (0.09, 0.17, 0.1), "mean": 0.0867, "tile": 0.6, "grain": 0.15, "depth": 0.0, "rough": 0.12,
                      "shine": 0.8, "dirt": 0.0, "foot": 0.0, "glow": 0.25}),
    "frasco_ambar": (SHARED + "solido", {**pair("painted_concrete_02"), "stain": STAIN},
                     {"tint": (0.27, 0.13, 0.05), "mean": 0.0867, "tile": 0.6, "grain": 0.15, "depth": 0.0, "rough": 0.12,
                      "shine": 0.8, "dirt": 0.0, "foot": 0.0, "glow": 0.25}),
    # Dinheiro: papel verde acinzentado, e o desenho da nota mais escuro.
    "nota": (SHARED + "solido", {**pair("rough_linen"), "stain": STAIN},
             {"tint": (0.27, 0.34, 0.23), "mean": 0.3977, "tile": 0.35, "grain": 0.25, "depth": 0.2, "rough": 0.92,
              "shine": 0.1, "dirt": 0.0, "foot": 0.0, "mirror": 0.0}),
    "nota_escura": (SHARED + "solido", {**pair("rough_linen"), "stain": STAIN},
                    {"tint": (0.1, 0.15, 0.09), "mean": 0.3977, "tile": 0.35, "grain": 0.25, "depth": 0.2, "rough": 0.92,
                     "shine": 0.1, "dirt": 0.0, "foot": 0.0, "mirror": 0.0}),
    # Tela acesa: apaga junto com a luz do andar.
    "tela_sala": (SHARED + "luz", {}, {"tint": (0.86, 0.84, 0.74), "power": 0.6}),
    "persiana_sala": (SHARED + "solido", {**pair("painted_metal_shutter"), "stain": STAIN},
                      {"tint": (0.105, 0.103, 0.113), "mean": 0.2283, "tile": 1.7, "grain": 0.9, "depth": 1.0,
                       "rough": 0.55, "metal": 0.15, "shine": 0.45, "worn": 0.0}),
}


# Vidro: o único que é transparente.
GLASS = """[gd_resource type="StandardMaterial3D" format=3]

[resource]
resource_name = "vidro_sala"
transparency = 1
albedo_color = Color(0.74, 0.78, 0.76, 0.2)
metallic_specular = 0.9
roughness = 0.08
"""


def value(v):
    if isinstance(v, tuple):
        return "Color(%s, 1)" % ", ".join("%g" % c for c in srgb(v))
    return repr(float(v))


def write():
    os.makedirs(HOME, exist_ok=True)
    for name, (shader, textures, numbers) in ALL.items():
        path = os.path.join(HOME, name + ".tres")
        head = '[gd_resource type="ShaderMaterial" format=3]'
        if os.path.exists(path):
            uid = re.search(r'uid="[^"]+"', open(path, encoding="utf-8").readline())
            if uid:
                head = '[gd_resource type="ShaderMaterial" format=3 %s]' % uid.group(0)
        lines = [head, "", '[ext_resource type="Shader" path="%s.gdshader" id="shader"]' % shader]
        lines += ['[ext_resource type="Texture2D" path="%s" id="%s"]' % (file, key) for key, file in textures.items()]
        lines += ["", "[resource]", 'resource_name = "%s"' % name, 'shader = ExtResource("shader")']
        lines += ['shader_parameter/%s = ExtResource("%s")' % (key, key) for key in textures]
        lines += ["shader_parameter/%s = %s" % (key, value(v)) for key, v in numbers.items()]
        with open(path, "w", encoding="utf-8", newline="\n") as out:
            out.write("\n".join(lines) + "\n")


    with open(os.path.join(HOME, "vidro_sala.tres"), "w", encoding="utf-8", newline="\n") as out:
        out.write(GLASS)


def place_of(name):
    if name in ALL or name == "vidro_sala":
        return OWN + name + ".tres"
    shared = os.path.join(ROOT, "levels", "surface", "bunker", name + ".tres")
    if not os.path.exists(shared) or "shader_parameter/cut = 1" in open(shared, encoding="utf-8").read():
        return None
    return SHARED + name + ".tres"


def pieces():
    folder = os.path.join(ROOT, "levels", "bunker", "pieces")
    for file in sorted(os.listdir(folder)):
        if not file.endswith(".glb.import"):
            continue
        blob = open(os.path.join(folder, file[:-7]), "rb").read()
        size = int.from_bytes(blob[12:16], "little")
        found = re.search(r'"materials":\[(.*?)\],"meshes"', blob[20:20 + size].decode("utf-8"), re.S)
        # As letras do chão não têm material.
        names = sorted(re.findall(r'"name":"([a-z_]+)"', found.group(1))) if found else []
        for name in names:
            if place_of(name) is None:
                raise SystemExit("%s: sem material %s" % (file, name))
        # Na mesma ordem e com os mesmos campos que o Godot escreve, para não mudar o arquivo à toa.
        entry = '"%s": {\n"use_external/enabled": true,\n"use_external/fallback_path": "%s",\n"use_external/path": "%s"\n}'
        entries = ",\n".join(entry % (n, place_of(n), place_of(n)) for n in names)
        path = os.path.join(folder, file)
        text = open(path, encoding="utf-8").read()
        fixed = text
        if names:
            fixed = re.sub(r"_subresources=\{.*?\}\n(?=gltf/)", '_subresources={\n"materials": {\n%s\n}\n}\n' % entries,
                           text, flags=re.S)
        fixed = fixed.replace("meshes/generate_lods=true", "meshes/generate_lods=false")
        if fixed != text:
            open(path, "w", encoding="utf-8", newline="\n").write(fixed)
            print("peca", file, names)


if __name__ == "__main__":
    pieces() if "pecas" in sys.argv else write()
