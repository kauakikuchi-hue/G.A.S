"""Mapas de medida (assar.py) + cor original -> cor, relevo e brilho de cada corpo.

Regras do guia de personagens do Dota 2: pé escuro e cabeça clara, cada peça com tom próprio e
brilho por material. Grava em art_source/corpos/mapas/; quem põe no jogo é vestir.py.

    python art_source/corpos/pintar.py <pasta dos assados> <nome> [<nome> ...]
"""

import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(HERE)
SIZE = 1024


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def picture(image):
    image = image.convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
    return np.asarray(image, np.float32) / 255


def color_in(path, name="olor"):
    """A cor original, de dentro de um .glb ou de um .jpg; `name` é parte do nome da imagem."""
    if not path.endswith(".glb"):
        return picture(Image.open(path))
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    scene, data = json.loads(raw[20 : 20 + size]), raw[28 + size :]
    image = next(i for i in scene["images"] if name in i["name"])
    view = scene["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    return picture(Image.open(io.BytesIO(data[start : start + view["byteLength"]])))


def height_of(name):
    """Altura de um material do Poly Haven, com média zero e desvio um."""
    path = os.path.join(HERE, "materiais", name + ".jpg")
    height = np.asarray(Image.open(path).convert("L"), np.float32) / 255
    return (height - height.mean()) / height.std()


LINEN, LEATHER, PLASTER = (
    height_of(n) for n in ("rough_linen", "fabric_leather_01", "painted_concrete_02")
)


def wrap(texture, place, normal, span):
    """Projeta uma imagem pelos três lados do corpo parado; `span` = metros de uma repetição."""
    side = texture.shape[0]
    weight = np.abs(normal) ** 6
    weight /= weight.sum(2, keepdims=True) + 1e-9
    out = 0
    for axis, (a, b) in enumerate(((1, 2), (0, 2), (0, 1))):
        u, v = place[..., a] / span % 1 * side, -place[..., b] / span % 1 * side
        out = out + weight[..., axis] * map_coordinates(texture, [v, u], order=1, mode="grid-wrap")
    return out


def relief(height, strength):
    dx, dy = np.gradient(height, axis=1), np.gradient(height, axis=0)
    normal = np.stack([-dx * strength, dy * strength, np.ones_like(height)], 2)
    return normal / np.linalg.norm(normal, axis=2, keepdims=True)


def grow(data, inside):
    """Estende para fora das ilhas, para a emenda não aparecer."""
    spot = distance_transform_edt(~inside, return_distances=False, return_indices=True)
    return data[spot[0], spot[1]]


class Body:
    def __init__(self, folder, name):
        maps = np.load(os.path.join(folder, name + ".npz"))
        self.place = maps["pos"].astype(np.float32)
        self.normal = maps["nor"].astype(np.float32)
        self.inside = np.abs(self.place).sum(2) > 0
        parts = np.concatenate([maps["reg1"], maps["reg2"]], 2).astype(np.float32)
        self.head, self.hand, self.foot, self.arm, self.torso, self.leg = np.moveaxis(parts, 2, 0)
        edge = maps["edge"].astype(np.float32)
        self.hollow = gaussian_filter(np.clip(edge[..., 2], 0, 1), 1)
        self.bend = np.clip((1 - edge[..., 0]) * 2, 0, 1) * smooth(0.53, 0.60, edge[..., 1])
        z = self.place[..., 2]
        self.z = z - z[self.inside].min()
        self.tall = self.z[self.inside].max()
        self.up = self.z / self.tall

    def wrap(self, texture, span):
        return wrap(texture, self.place, self.normal, span)

    def save(self, name, color=None, normal=None, rough=None, shade=None, steel=None):
        folder = os.path.join(HERE, "mapas")
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, name)
        if color is not None:
            _write(to_srgb(grow(color, self.inside)), path + "_cor.jpg", 92)
        if normal is not None:
            _write(grow(normal, self.inside) * 0.5 + 0.5, path + "_relevo.jpg", 95)
        if rough is not None:
            orm = np.stack([shade, rough, np.zeros_like(rough) if steel is None else steel], 2)
            _write(grow(orm, self.inside), path + "_orm.jpg", 90, SIZE // 2)


def _write(data, path, quality, side=SIZE):
    image = Image.fromarray((np.clip(data, 0, 1) * 255).round().astype(np.uint8))
    if side != SIZE:
        image = image.resize((side, side), Image.LANCZOS)
    image.save(path, quality=quality, subsampling=0)


# --- Agentes ------------------------------------------------------------------------------

AGENTS = {
    "agente_1": "agente_1/agente_1_rig_godot.glb",
    "agente_2": "agente_2/agente_2_rig_godot.glb",
    "agente_3": "equipe/agente_3.jpg",
    "agente_4": "equipe/agente_4.glb",
    "agente_5": "equipe/agente_5.jpg",
}

## Quanto da luz original fica na rede de camuflagem.
NET = 0.42


def paint_agents(folder):
    """Os cinco dividem a malha: relevo e brilho saem uma vez, a cor muda só no número."""
    body = Body(folder, "agente")
    x, y, z = np.moveaxis(body.place, 2, 0)
    inside, wide = body.inside, np.abs(x)
    light = color_in(os.path.join(ART, AGENTS["agente_1"])).mean(2)
    low = grow(np.minimum(light, 0.3), inside)
    coarse, fine = low - gaussian_filter(low, 10), low - gaussian_filter(low, 3)

    # Peças, pela posição no corpo parado (metros do modelo; 0,937 de altura).
    head = body.head > 0.5
    face = head & (y < -0.03) & (z < 0.775 - np.maximum(wide - 0.09, 0) * 1.35) & (wide < 0.165)
    neck = head & (z < 0.645) & ~face
    helmet = head & ~face & ~neck
    rim = np.abs(np.hypot(wide - 0.0715, z - 0.714) - 0.056) < 0.009
    filter_can = face & (np.hypot(x, z - 0.605) < 0.062) & (y < -0.15)
    boots = (body.foot > 0.5) | ((body.leg > 0.4) & (z < 0.115))
    trunk, legs = body.torso, body.leg
    pouch_side = (wide > 0.115) & (z > 0.19) & (z < 0.315) & (legs + trunk > 0.5)
    pouch_front = (wide < 0.075) & (z > 0.345) & (z < 0.475) & (y < -0.105)

    tone = np.full(z.shape, 0.050, np.float32)
    rough = np.full(z.shape, 0.92, np.float32)
    cloth, hide, shell = np.ones_like(tone), np.zeros_like(tone), np.zeros_like(tone)

    def put(where, light, dull, weave, skin=0.0, cast=0.0):
        tone[where], rough[where] = light, dull
        cloth[where], hide[where], shell[where] = weave, skin, cast

    # Tom (linear), aspereza, trama, couro e casca: escuro embaixo, claro em cima.
    put(legs > 0.5, 0.0125, 0.95, 1.0)
    put(body.arm > 0.5, 0.0215, 0.93, 1.0)
    put(trunk > 0.5, 0.018, 0.90, 0.8)
    put((trunk > 0.5) & (z > 0.335) & (wide < 0.16), 0.0135, 0.78, 0.7)  # colete
    put((trunk + legs > 0.5) & (z > 0.30) & (z <= 0.345), 0.008, 0.5, 0.2, 0.5)  # cinto
    put((trunk > 0.4) & (y > 0.09) & (z > 0.47) & (wide < 0.10), 0.026, 0.7, 0.4)  # costas
    put(pouch_side | pouch_front, 0.031, 0.80, 0.8)
    put((body.arm > 0.3) & (z > 0.545) & (wide > 0.13) & (wide < 0.225), 0.033, 0.75, 0.7)
    put((legs > 0.5) & (y < -0.045) & (z > 0.145) & (z < 0.235), 0.024, 0.36, 0, 0.1, 0.5)
    put(body.hand > 0.5, 0.009, 0.48, 0, 0.8)
    put(boots, 0.0085, 0.36, 0, 1.0)
    put(boots & (z < 0.034), 0.005, 0.9, 0, 0, 0.6)
    put(neck, 0.010, 0.9, 0.8)
    put(face, 0.0085, 0.34, 0, 0.35)
    put(helmet, 0.028, 0.40, 0, 0, 0.7)
    put(helmet & (z < 0.80), 0.019, 0.46, 0, 0, 0.7)
    put(rim & face, 0.062, 0.28, 0)
    put(filter_can, 0.036, 0.34, 0, 0, 0.3)
    tone, rough, cloth, hide, shell = (
        gaussian_filter(grow(a, inside), 1.2) for a in (tone, rough, cloth, hide, shell)
    )

    weave, grain, cast = body.wrap(LINEN, 0.085), body.wrap(LEATHER, 0.16), body.wrap(PLASTER, 0.5)
    worn = 1 + 0.16 * cloth * weave + 0.10 * hide * grain + 0.10 * shell * cast
    detail = np.clip(1 + 9 * coarse + 7 * fine, 0.35, 2.1)
    value = tone * (0.78 + 0.5 * smooth(0.05, 0.9, z)) * worn * detail
    value *= 0.35 + 0.65 * body.hollow**0.8
    value += body.bend * 1.1 * (0.05 + value) * (0.55 + 0.45 * np.clip(cast * 0.5 + 0.5, 0, 1))
    warm = hide > 0.4
    tint = np.stack([np.where(warm, 1.06, 0.97), np.ones_like(tone), np.where(warm, 0.93, 1.07)], 2)
    base = value[..., None] * tint

    height = low * 5.5 + fine * 5 + 0.030 * cloth * weave + 0.034 * hide * grain + 0.02 * shell * cast
    dull = np.clip(rough - 0.12 * body.bend + 0.05 * cast * shell - 0.4 * fine, 0.12, 1)
    shade = 0.35 + 0.65 * body.hollow
    body.save("agente", normal=relief(height, 5.0), rough=dull, shade=shade)
    # A rede do 2 é da mesma cor do uniforme, só um pouco mais clara nas pontas.
    net = to_linear(color_in(os.path.join(ART, AGENTS["agente_2"]), "capa_cor"))
    _write(to_srgb(net * NET), os.path.join(HERE, "mapas", "capa_cor.jpg"), 92)
    for name, source in AGENTS.items():
        ink = smooth(0.45, 0.70, color_in(os.path.join(ART, source)).mean(2))[..., None]
        letter = np.array([0.62, 0.61, 0.64]) * (0.75 + 0.25 * body.hollow[..., None])
        body.save(name, color=base * (1 - ink) + letter * ink)


# --- Mutantes -----------------------------------------------------------------------------

BONE, BRUISE, MOSS = (0.170, 0.135, 0.095), (0.080, 0.043, 0.070), (0.105, 0.112, 0.050)

## Cores (sRGB, 0 a 1) que são roupa ou cabelo e cores que são carne, por corpo vestido.
DRESSED = {
    "capanga_pequeno": {
        "cloth": [(0.30, 0.27, 0.28), (0.36, 0.33, 0.27), (0.22, 0.20, 0.19), (0.38, 0.35, 0.36)],
        "flesh": [(0.70, 0.54, 0.48), (0.52, 0.36, 0.45), (0.58, 0.50, 0.36), (0.56, 0.43, 0.40)],
    },
    "capanga_medio": {
        "cloth": [(0.38, 0.35, 0.28), (0.38, 0.33, 0.36), (0.20, 0.18, 0.15), (0.32, 0.29, 0.27)],
        "flesh": [(0.82, 0.62, 0.52), (0.55, 0.42, 0.42), (0.64, 0.55, 0.40), (0.52, 0.36, 0.42)],
    },
    "vilao": {
        "cloth": [(0.30, 0.30, 0.26), (0.36, 0.27, 0.24), (0.42, 0.40, 0.35), (0.18, 0.17, 0.15)],
        "flesh": [(0.72, 0.48, 0.48), (0.65, 0.42, 0.55), (0.85, 0.75, 0.62), (0.55, 0.32, 0.42)],
    },
    "doutor": {
        "cloth": [(0.26, 0.20, 0.22), (0.30, 0.22, 0.28), (0.38, 0.40, 0.48), (0.35, 0.29, 0.32)],
        "flesh": [(0.44, 0.27, 0.42), (0.74, 0.64, 0.60), (0.58, 0.44, 0.48), (0.80, 0.70, 0.62)],
    },
    "matriarca": {
        "cloth": [(0.27, 0.21, 0.21), (0.33, 0.26, 0.26), (0.20, 0.16, 0.16), (0.36, 0.31, 0.24)],
        "flesh": [(0.70, 0.55, 0.50), (0.56, 0.38, 0.47), (0.58, 0.54, 0.32), (0.80, 0.68, 0.62)],
    },
}
FLESH = ("perseguidor", "investida", "tanque", "atirador", "controlador", "devorador")

## Quanto do original fica (o resto vai para osso e hematoma) e quanto clareia o corpo todo.
KEEP = {"tanque": 0.30, "devorador": 0.34, "controlador": 0.42, "vilao": 0.38}
LIFT = {"perseguidor": 1.15}


def nearest(color, look):
    """1 onde a cor está mais perto da carne que da roupa, com passagem suave."""
    blurred = gaussian_filter(color, (3, 3, 0))
    gap = {}
    for kind, tones in look.items():
        gap[kind] = np.min([np.linalg.norm(blurred - np.array(t), axis=2) for t in tones], 0)
    return gaussian_filter(smooth(-0.06, 0.06, gap["cloth"] - gap["flesh"]), 1.0)


def paint_mutant(folder, name):
    body = Body(folder, name)
    seen = color_in(os.path.join(ART, "monstros", name + "_rig.glb"))
    old = grow(to_linear(seen), body.inside)
    light = old.mean(2)
    log = np.log(light + 0.01)
    coarse, fine = log - gaussian_filter(log, 14), log - gaussian_filter(log, 3)
    flesh = nearest(grow(seen, body.inside), DRESSED[name]) if name in DRESSED else 1.0
    flesh = np.broadcast_to(np.float32(flesh), light.shape)
    grain, cast = body.wrap(LEATHER, 0.10 * body.tall / 0.65), body.wrap(PLASTER, 0.35)
    weave = body.wrap(LINEN, 0.075)
    rise = 0.40 + 0.66 * smooth(0.04, 0.78, body.up)

    # Carne: osso onde o original é claro e amarelado, hematoma onde é roxo.
    red, green, blue = np.moveaxis(old, 2, 0)
    pale = green / ((red + blue) * 0.5 + 1e-3)
    mossy = smooth(1.02, 1.14, green / (red + 1e-3) + 0.10)
    warm = smooth(0.62, 0.98, gaussian_filter(pale, 2) + 0.35 * coarse)[..., None]
    paint = np.array(BRUISE) * (1 - warm) + np.array(BONE) * warm
    paint = paint * (1 - 0.45 * mossy[..., None]) + np.array(MOSS) * 0.72 * mossy[..., None]
    average = light[body.inside & (flesh > 0.5)].mean()
    paint = paint * (0.50 + 0.75 * np.clip(light / average, 0, 2.2))[..., None]
    keep = KEEP.get(name, 0.62 if name in DRESSED else 0.36)
    dimmed = old * (paint[body.inside].mean() / old[body.inside & (flesh > 0.5)].mean())
    meat = dimmed * keep * 1.15 + paint * (1 - keep)
    carve = np.exp(1.45 * coarse + 0.9 * fine) * (0.28 + 0.72 * body.hollow)
    meat = meat * (carve * (1 + 0.10 * grain + 0.06 * cast) * LIFT.get(name, 1.0))[..., None]
    limb = np.clip(smooth(0.5, 0.9, body.hand) * 0.85 + 0.6 * smooth(0.5, 0.9, body.foot), 0, 1)
    meat = meat * (1 - limb[..., None] * np.array([0.42, 0.52, 0.48]))
    meat = meat + body.bend[..., None] * np.array([0.080, 0.062, 0.050])
    wet = smooth(0.05, 0.55, 0.25 - coarse) * 0.55
    meat_dull = np.clip(0.74 - 0.40 * wet + 0.05 * grain, 0.24, 0.95)
    meat_height = coarse * 1.1 + fine * 0.6 + 0.05 * grain

    # Roupa: quase preta, com trama. Bota, luva e cinto são couro, mais lisos.
    hide = np.clip(smooth(0.35, 0.6, body.foot) + (body.leg > 0.4) * smooth(0.13, 0.09, body.up), 0, 1)
    grey = light[..., None] + (old - light[..., None]) * 0.75
    tone = grey * (0.36 - 0.12 * hide)[..., None] * np.array([1.0, 0.98, 1.0])
    gloss = smooth(0.25, 0.45, (seen.max(2) - seen.min(2)) / (seen.max(2) + 1e-3)) * (seen.max(2) > 0.55)
    tone = tone * (1 - gloss[..., None]) + old * 0.62 * gloss[..., None]  # faixas de segurança
    folds = np.exp(1.7 * coarse + 1.3 * fine) * (0.32 + 0.68 * body.hollow)
    tone = tone * (folds * (1 + 0.15 * (1 - hide) * weave + 0.09 * hide * grain))[..., None]
    tone = tone + body.bend[..., None] * (0.030 + 0.8 * tone)
    cloth_dull = np.clip(0.90 - 0.42 * hide - 0.15 * body.bend + 0.05 * grain, 0.3, 1)
    cloth_height = coarse * 0.9 + fine * 0.7 + 0.045 * (1 - hide) * weave + 0.045 * hide * grain

    part = flesh[..., None]
    color = (tone * (1 - part) + meat * part) * rise[..., None]
    dull = cloth_dull * (1 - flesh) + meat_dull * flesh
    height = cloth_height * (1 - flesh) + meat_height * flesh
    body.save(name, color, relief(height, 5.5), dull, 0.30 + 0.70 * body.hollow)


# --- Heróis -------------------------------------------------------------------------------

HEROES = ("shark", "quickstep", "meteoro")

## Cor original (sRGB) de cada peça do uniforme -> material. Vários tons podem ser do mesmo.
SUITS = {
    "shark": {
        "escama": [(0.02, 0.28, 0.85), (0.05, 0.52, 0.98), (0.02, 0.20, 0.62)],
        "borracha": [(0.93, 0.95, 0.99), (0.62, 0.72, 0.96)],
        "metal": [(0.96, 0.76, 0.05), (0.76, 0.58, 0.05)],
        "couro": [(0.70, 0.12, 0.14), (0.62, 0.62, 0.64)],
        "pele": [(0.84, 0.50, 0.42), (0.96, 0.82, 0.68), (0.62, 0.36, 0.28)],
    },
    "quickstep": {
        "malha": [(0.24, 0.27, 0.30), (0.12, 0.38, 0.46)],
        "membrana": [(0.66, 0.98, 0.02), (0.05, 0.70, 0.90), (0.35, 0.60, 0.40)],
        "borracha": [(0.88, 0.88, 0.89), (0.60, 0.62, 0.65)],
        "cabelo": [(0.32, 0.18, 0.10), (0.22, 0.12, 0.07)],
        "pele": [(0.86, 0.60, 0.48), (0.72, 0.44, 0.34)],
    },
    "meteoro": {
        "trama": [(0.98, 0.38, 0.02), (0.88, 0.16, 0.10), (0.98, 0.54, 0.04)],
        "metal": [(0.99, 0.73, 0.04), (0.88, 0.60, 0.05)],
        "couro": [(0.36, 0.10, 0.52), (0.50, 0.12, 0.40)],
        "cabelo": [(0.14, 0.09, 0.07), (0.08, 0.05, 0.05)],
        "pele": [(0.52, 0.29, 0.18), (0.38, 0.20, 0.12)],
    },
}


def _tile(draw, side=512):
    """Altura desenhada por conta, sem emenda, com média zero e desvio um."""
    v, u = np.mgrid[0:side, 0:side].astype(np.float32) / side
    height = np.float32(draw(u, v))
    return (height - height.mean()) / height.std()


def _scales(u, v, count=8):
    """Dentículos de tubarão: escamas em fiada, cada uma com três quilhas."""
    best = np.zeros_like(u)
    for row in range(-1, 2):
        line = np.floor(v * count) + row
        x = (u * count + 0.5 * (line % 2)) % 1 - 0.5
        y = v * count - line
        far = np.sqrt((x * 1.75) ** 2 + ((y - 0.5) * 0.95) ** 2)
        lift = np.clip(1 - far, 0, 1) ** 0.5 * (0.55 + 0.45 * np.clip(y, 0, 1.4))
        keel = 0.10 * np.cos(x * 6.2832 * 3) * smooth(0.95, 0.4, far)
        best = np.maximum(best, lift + keel * (lift > 0.05))
    return best


def _knit(u, v, count=10):
    """Malha esportiva: furos em favo."""
    best = np.ones_like(u)
    for shift in (0.0, 0.5):
        x = (u * count + shift) % 1 - 0.5
        y = (v * count + shift) % 1 - 0.5
        best = np.minimum(best, smooth(0.13, 0.33, np.hypot(x, y)))
    return best


def _twill(u, v, count=12):
    """Trama grossa em diagonal, um fio por cima e outro por baixo."""
    x, y = (u * count) % 1 - 0.5, (v * count) % 1 - 0.5
    over = ((np.floor(u * count) + np.floor(v * count)) % 2) * 2 - 1
    return np.where(over > 0, np.cos(x * np.pi) + 0.35 * np.cos(y * np.pi),
                    np.cos(y * np.pi) * 0.8 + 0.2 * np.cos(x * np.pi))


def _ribs(u, v, count=9):
    """Membrana costurada em gomos finos."""
    return np.abs(np.sin(np.pi * (v * count + 0.10 * np.sin(6.2832 * u * 2)))) ** 0.6


def _strands(u, v):
    """Fios de cabelo em mechas."""
    wave = u + 0.018 * np.sin(6.2832 * v * 2)
    return sum(np.sin(6.2832 * (wave * n + p)) / k
               for n, p, k in ((9, 0.1, 1.0), (23, 0.4, 1.3), (47, 0.7, 1.8), (71, 0.2, 2.4)))


def _creases(u, v):
    """Rugas de tecido esticado: cristas compridas e tortas."""
    bent = v * 5 + 0.55 * np.sin(6.2832 * u + 1.0) + 0.30 * np.sin(6.2832 * (2 * u + v))
    swell = 0.5 + 0.5 * np.sin(6.2832 * (u + v))
    return (1 - np.abs(np.sin(np.pi * bent))) ** 2.2 * swell


## Material -> desenho, repetição em fração da altura do corpo, altura do relevo, quanto o desenho
## aparece na cor, aspereza, metal e quanto amassa.
CLOTHS = {
    "escama": (_tile(_scales), 0.16, 0.085, 0.13, 0.36, 0.0, 0.10),
    "malha": (_tile(_knit), 0.11, 0.075, 0.17, 0.82, 0.0, 0.16),
    "membrana": (_tile(_ribs), 0.17, 0.060, 0.09, 0.40, 0.0, 0.14),
    "trama": (_tile(_twill), 0.10, 0.070, 0.13, 0.72, 0.0, 0.20),
    "borracha": (PLASTER, 0.30, 0.020, 0.04, 0.42, 0.0, 0.0),
    "couro": (LEATHER, 0.13, 0.070, 0.12, 0.55, 0.0, 0.12),
    "metal": (PLASTER, 0.22, 0.030, 0.08, 0.30, 0.75, 0.0),
    "cabelo": (_tile(_strands), 0.10, 0.120, 0.24, 0.50, 0.0, 0.0),
    "pele": (LEATHER, 0.16, 0.022, 0.04, 0.60, 0.0, 0.0),
}


def shares(seen, suit):
    """Quanto de cada material há em cada ponto; a soma dá um."""
    soft = gaussian_filter(seen, (1.2, 1.2, 0))
    gaps = {
        kind: np.min([np.linalg.norm(soft - np.array(t, np.float32), axis=2) for t in tones], 0)
        for kind, tones in suit.items()
    }
    nearest_one = np.argmin(np.stack(list(gaps.values())), 0)
    parts = {k: gaussian_filter(np.float32(nearest_one == i), 0.9) for i, k in enumerate(gaps)}
    whole = sum(parts.values())
    return {k: p / whole for k, p in parts.items()}


def paint_hero(folder, name):
    """A cor de revista fica; cada peça ganha o relevo, o brilho e o desgaste do material dela."""
    body = Body(folder, name)
    seen = grow(color_in(os.path.join(ART, "monstros", name + "_rig.glb")), body.inside)
    old = to_linear(seen)
    light = old.mean(2)
    log = np.log(light + 0.02)
    fine = log - gaussian_filter(log, 3)
    stains = body.wrap(PLASTER, 0.55 * body.tall)
    folds = body.wrap(_tile(_creases), 0.42 * body.tall)
    parts = shares(seen, SUITS[name])

    height, print_, dull, steel, creased = (np.zeros_like(light) for _ in range(5))
    seam = np.zeros_like(light)
    for kind, part in parts.items():
        look, span, tall, shown, rough, metal, give = CLOTHS[kind]
        grain = np.clip(body.wrap(look, span * body.tall), -2.2, 2.2)
        height += part * tall * grain
        print_ += part * shown * grain
        dull += part * rough
        steel += part * metal
        creased += part * give
        # Friso e placa são peças por cima do tecido.
        height += {"borracha": 0.30, "metal": 0.42, "couro": 0.12}.get(kind, 0) * gaussian_filter(part, 1.4)
        seam = np.maximum(seam, 4 * part * (1 - part))
    seam = gaussian_filter(seam, 0.8)
    ridge = np.clip(folds, -1, 2.5) * creased
    height += 0.55 * ridge + 0.16 * fine - 0.10 * seam

    # Luz pintada: dobra funda escura, quina clara, e o pé mais escuro que a cabeça.
    volume = (0.52 + 0.58 * smooth(0.03, 0.8, body.up)) * (0.30 + 0.70 * body.hollow)
    color = old * (volume * np.clip(1 + print_ + 0.95 * ridge, 0.35, 1.6))[..., None]
    color *= (1 - 0.42 * seam)[..., None]
    # Uso: fuligem nas reentrâncias e na canela, tinta gasta na quina.
    grime = smooth(0.2, 1.7, stains + 1.5 * (1 - body.hollow)) * smooth(0.75, 0.05, body.up)
    grime *= 1 - 0.8 * parts["pele"]
    soot = np.array([0.050, 0.044, 0.052])
    color = color * (1 - 0.55 * grime)[..., None] + soot * (0.45 * grime)[..., None]
    worn = body.bend * smooth(-0.6, 0.8, stains)
    color = color + worn[..., None] * (0.05 + 0.55 * old)
    dull = np.clip(dull + 0.05 * print_ / 0.13 + 0.22 * grime - 0.10 * worn, 0.2, 0.95)
    shade = 0.32 + 0.68 * body.hollow
    body.save(name, color, relief(height, 5.5), dull, shade, steel * (1 - grime))


# --- Placa do Brutamontes -----------------------------------------------------------------

## Largura e altura em metros, iguais às de placa.py.
SLAB = (2.16, 1.34)
RIVETS = [(x, y) for x in (-0.93, -0.31, 0.31, 0.93) for y in (-0.575, 0.575)]
DENTS = [(-0.42, 0.10, 0.055), (0.55, -0.22, 0.045), (0.18, 0.22, 0.035), (-0.70, -0.30, 0.04),
         (0.74, 0.20, 0.03), (-0.12, -0.36, 0.03)]


def paint_plate():
    """Aço escuro de porta de bunker: moldura gasta, ferrugem nos rebites e marcas de tiro."""
    rng = np.random.default_rng(7)
    across = (np.arange(SIZE) + 0.5) / SIZE
    x, y = np.meshgrid((across - 0.5) * SLAB[0], (0.5 - across) * SLAB[1])

    def tiled(texture, span):
        u, v = (x / span % 1) * texture.shape[0], (-y / span % 1) * texture.shape[0]
        return map_coordinates(texture, [v, u], order=1, mode="grid-wrap")

    steel, blotch = tiled(height_of("metal_plate_02"), 1.1), tiled(PLASTER, 0.9)
    edge = np.minimum(SLAB[0] / 2 - np.abs(x), SLAB[1] / 2 - np.abs(y))
    frame = 1 - smooth(0.105, 0.112, edge)
    lip = np.exp(-(((edge - 0.108) / 0.010) ** 2)) + np.exp(-(((edge - 0.008) / 0.012) ** 2))
    height, bare, rust = 0.05 * steel, 0.75 * np.clip(lip, 0, 1), np.zeros_like(x)
    shade = 1 - 0.55 * np.exp(-(((edge - 0.125) / 0.022) ** 2))
    for px, py in RIVETS:
        far = np.hypot(x - px, y - py)
        shade *= 1 - 0.5 * np.exp(-(((far - 0.045) / 0.014) ** 2))
        streak = np.exp(-(((x - px) / 0.022) ** 2)) * (y < py) * np.exp((y - py) / 0.16)
        rust = np.maximum(rust, np.maximum(np.exp(-((far / 0.07) ** 4)), streak))
        bare = np.maximum(bare, 0.8 * np.exp(-((far / 0.03) ** 4)))
    pits = np.zeros_like(x)
    for px, py, size in DENTS:
        far = np.hypot(x - px, y - py) / size
        pits = np.maximum(pits, np.exp(-(far**4)))
        ring = np.exp(-(((far - 1.15) / 0.28) ** 2))
        bare = np.maximum(bare, ring * (0.65 + 0.35 * np.sin(np.arctan2(y - py, x - px) * 7)))
        height += -1.6 * np.exp(-(far**2)) + 0.5 * ring
    scratch = np.zeros_like(x)
    for _ in range(150):
        length = rng.uniform(0.04, 0.55) * SIZE / 2
        start, turn = rng.uniform(0, SIZE, 2), rng.normal(0.5, 0.75)
        steps = np.linspace(0, 1, int(length * 1.5) + 2)
        bow = rng.normal(0, 0.05) * length * np.sin(steps * np.pi)
        row = start[0] + np.sin(turn) * steps * length + np.cos(turn) * bow
        column = start[1] + np.cos(turn) * steps * length - np.sin(turn) * bow
        inside = (row >= 0) & (row < SIZE) & (column >= 0) & (column < SIZE)
        fade = np.sin(steps * np.pi) ** 0.5 * rng.uniform(0.25, 1.0)
        spot = row[inside].astype(int), column[inside].astype(int)
        scratch[spot] = np.maximum(scratch[spot], fade[inside])
    scratch = np.clip(gaussian_filter(scratch, 0.7) * 1.8, 0, 1)
    bare = np.clip(np.maximum(bare * smooth(-0.9, 0.5, blotch), scratch * 0.8), 0, 1)
    rust = np.clip(rust * smooth(-1.2, 0.6, blotch) + 0.5 * smooth(1.0, 2.0, blotch), 0, 1)
    rust *= 1 - 0.8 * scratch
    low = 0.62 + 0.38 * smooth(-0.67, 0.2, y)
    paint = (0.040 * (1 + 0.22 * steel + 0.10 * blotch) * (1 + 0.35 * frame))[..., None]
    color = paint * np.array([0.94, 0.99, 1.08])
    color = color * (1 - rust[..., None]) + np.array([0.082, 0.036, 0.016]) * rust[..., None]
    color = color * (1 - bare[..., None]) + np.array([0.24, 0.245, 0.26]) * bare[..., None]
    color = color * (1 - 0.92 * pits[..., None]) * (shade * low)[..., None]
    dull = 0.46 + 0.42 * rust - 0.12 * bare + 0.04 * steel
    height += -0.35 * scratch + 0.25 * rust * blotch
    metal = 0.55 * (1 - rust) + 0.3 * bare
    path = os.path.join(HERE, "mapas", "placa")
    _write(to_srgb(color), path + "_cor.jpg", 92)
    _write(relief(gaussian_filter(height, 0.8), 1.6) * 0.5 + 0.5, path + "_relevo.jpg", 95)
    _write(np.stack([shade, dull, metal], 2), path + "_orm.jpg", 90, SIZE // 2)


if __name__ == "__main__":
    work, *names = sys.argv[1:]
    for item in names:
        if item == "agentes":
            paint_agents(work)
        elif item == "placa":
            paint_plate()
        elif item in HEROES:
            paint_hero(work, item)
        else:
            paint_mutant(work, item)
        print("PINTADO", item, flush=True)
