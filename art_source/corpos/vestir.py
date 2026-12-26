"""Põe os mapas de pintar.py dentro dos corpos do jogo, sem mexer em malha, osso nem animação.

Rodar depois de gerar um corpo de novo (converter.py, converter_rig.py ou montar.py). Pode
rodar quantas vezes quiser: troca os mapas que já estiverem lá.

    python art_source/corpos/vestir.py <nome> [<nome> ...]     veste
    python art_source/corpos/vestir.py importados              liga a compressão de vídeo
"""

import glob
import json
import os
import re
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(HERE))
MAPS = os.path.join(HERE, "mapas")
RELIEF, ORM, NET = "relevo", "orm", "capa_cor"
HEROES = ("shark", "quickstep", "meteoro")
## Peças de aço de verdade; os heróis também têm dourado. O resto é pano, couro e pele.
METAL = ("placa",)
## Vidro da máscara: liso o bastante para mostrar as lâmpadas da sala.
LENS = 0.08
## Agentes com arquivo próprio; o 3 e o 5 usam o corpo do 1 com outra cor.
BODIES = {"agente_%d" % n: "agents/agent_%d/agent_%d.glb" % (n, n) for n in (1, 2, 4)}
BODIES["clube"] = "levels/lobby/club_agent.glb"
SKINS = {"agente_%d" % n: "agents/agent_%d/agent_%d_skin.jpg" % (n, n) for n in (3, 5)}


def path_of(name):
    if name in BODIES:
        return BODIES[name]
    return "%s/models/%s.glb" % ("heroes" if name in HEROES else "enemies", name)


def read(path):
    with open(path, "rb") as body:
        raw = body.read()
    size = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20 : 20 + size]), raw[28 + size :]


def write(path, scene, chunks):
    data = b""
    for view, chunk in zip(scene["bufferViews"], chunks):
        view["byteOffset"], view["byteLength"] = len(data), len(chunk)
        data += chunk + b"\0" * (-len(chunk) % 4)
    scene["buffers"] = [{"byteLength": len(data)}]
    text = json.dumps(scene, separators=(",", ":"), ensure_ascii=False).encode()
    text += b" " * (-len(text) % 4)
    total = 28 + len(text) + len(data)
    with open(path, "wb") as out:
        out.write(b"glTF" + struct.pack("<II", 2, total))
        out.write(struct.pack("<I", len(text)) + b"JSON" + text)
        out.write(struct.pack("<I", len(data)) + b"BIN\0" + data)


def dress(name):
    path = os.path.join(GAME, path_of(name))
    scene, data = read(path)
    chunks = [
        data[v.get("byteOffset", 0) : v.get("byteOffset", 0) + v["byteLength"]]
        for v in scene["bufferViews"]
    ]
    # O corpo é o material com imagem de cor: a lente não tem, e a capa do 2 é outra peça.
    painted = [m for m in scene["materials"] if "baseColorTexture" in m["pbrMetallicRoughness"]]
    material = next(m for m in painted if m["name"] != "capa")
    look = material["pbrMetallicRoughness"]
    texture = scene["textures"][look["baseColorTexture"]["index"]]
    shared = "agente" if name in BODIES else name
    color = "agente_1" if name == "clube" else name
    files = {None: color + "_cor.jpg", RELIEF: shared + "_relevo.jpg", ORM: shared + "_orm.jpg"}
    slot = {None: look["baseColorTexture"]["index"]}
    for kind, file in files.items():
        with open(os.path.join(MAPS, file), "rb") as source:
            picture = source.read()
        found = [i for i, image in enumerate(scene["images"]) if image.get("name") == kind]
        if kind is None:
            index = texture["source"]
        elif found:
            index = found[0]
        else:
            chunks.append(picture)
            scene["bufferViews"].append({"buffer": 0, "byteLength": len(picture)})
            view = len(scene["bufferViews"]) - 1
            scene["images"].append({"name": kind, "mimeType": "image/jpeg", "bufferView": view})
            index = len(scene["images"]) - 1
        chunks[scene["images"][index]["bufferView"]] = picture
        scene["images"][index]["mimeType"] = "image/jpeg"
        if kind is not None:
            made = [i for i, t in enumerate(scene["textures"]) if t["source"] == index]
            if not made:
                scene["textures"].append(dict(texture, source=index))
                made = [len(scene["textures"]) - 1]
            slot[kind] = made[0]
    for image in scene["images"]:
        if image.get("name") == NET:
            with open(os.path.join(MAPS, NET + ".jpg"), "rb") as net:
                chunks[image["bufferView"]] = net.read()
    material["normalTexture"] = {"index": slot[RELIEF]}
    material["occlusionTexture"] = {"index": slot[ORM]}
    look["metallicRoughnessTexture"] = {"index": slot[ORM]}
    look["metallicFactor"], look["roughnessFactor"] = int(name in METAL + HEROES), 1
    for other in scene["materials"]:
        if other["name"] == "lente":
            other["pbrMetallicRoughness"]["roughnessFactor"] = LENS
    write(path, scene, chunks)
    print("VESTIDO", path_of(name), os.path.getsize(path) // 1024, "KB")


def compress_imported():
    """Textura de corpo vai comprimida para a placa de vídeo: um quarto da memória."""
    changed = 0
    folders = ("enemies/models/*", "heroes/models/*", "agents/agent_?/*", "levels/lobby/club_agent_*")
    for pattern in (folder + ".jpg" for folder in folders):
        for picture in glob.glob(os.path.join(GAME, pattern)):
            setup = picture + ".import"
            if not os.path.exists(setup):
                continue
            text = open(setup, encoding="utf8").read()
            relief = picture.endswith("_relevo.jpg")
            wanted = {
                "compress/mode": "2",
                "compress/high_quality": "true",
                "compress/normal_map": "1" if relief else "2",
                "mipmaps/generate": "true",
                "detect_3d/compress_to": "0",
            }
            fresh = text
            for key, value in wanted.items():
                fresh = re.sub("(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), fresh)
            if fresh != text:
                open(setup, "w", encoding="utf8", newline="\n").write(fresh)
                changed += 1
    print("IMPORTADOS", changed)


if __name__ == "__main__":
    for item in sys.argv[1:]:
        if item == "importados":
            compress_imported()
        elif item in SKINS:
            shutil.copyfile(os.path.join(MAPS, item + "_cor.jpg"), os.path.join(GAME, SKINS[item]))
            print("VESTIDO", SKINS[item])
        else:
            dress(item)
