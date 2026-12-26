"""Escreve uma sala da base a partir da planta: a cena em texto, a colisão e a tinta do chão.

Metros, com x para a direita e z para baixo, contados do canto de trás da sala (o de cima na tela).
Quem usa é salas.py. As paredes de trás são altas; as da frente ficam baixas, para a câmera ver dentro.
"""

import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HOME = os.path.join(ROOT, "levels", "base")
SURFACE = "res://levels/surface/bunker/"
PROPS = "res://levels/base/props/"
FONT = os.path.join(ROOT, "ui", "style", "gas_heavy.ttf")
THICK = 0.4
FAR, NEAR = 2.4, 0.42
DOOR = 2.6
PX = 80
WARM, COLD, WHITE = (1.0, 0.78, 0.52), (0.8, 0.9, 1.0), (1.0, 0.93, 0.84)
# Malhas que ficam fora do mapa de sombra: a sombra delas cai onde a câmera não vê. Medido peça por peça
# com a cena parada: tirar todas muda 0,02% dos pixels. As outras peças assim estão em QUIET, em materiais.py.
FLAT = {"Floor", "WallW", "WallE", "Curb", "Step", "Backstop", "Mat", "Stage", "Photo", "Shaft", "Track", "Card",
        "Lintel", "Strip", "Trim", "Fabric", "Plank", "Poster"}
# Camadas de luz, as mesmas de `HomeBase`: quem joga, cenário, rocha e agentes de folga.
PLAYER, SCENERY, ROCK, PEOPLE = 1, 2, 4, 8
# Quanto da cor da lâmpada chega em gente.
TINT_ON_PEOPLE = 0.2


def num(v):
    text = "%.4f" % v
    text = text.rstrip("0").rstrip(".") if "." in text else text
    return "0" if text in ("-0", "") else text


def vec(*v):
    return "Vector%d(%s)" % (len(v), ", ".join(num(c) for c in v))


def color(c):
    return "Color(%s, 1)" % ", ".join(num(v) for v in c)


def placed(at, yaw=0.0, scale=(1, 1, 1), pitch=0.0, roll=0.0):
    """Transform3D com giro em graus: primeiro roll, depois pitch, depois yaw."""
    if not isinstance(scale, tuple):
        scale = (scale, scale, scale)
    y, p, r = (math.radians(a) for a in (yaw, pitch, roll))
    ry = ((math.cos(y), 0, math.sin(y)), (0, 1, 0), (-math.sin(y), 0, math.cos(y)))
    rx = ((1, 0, 0), (0, math.cos(p), -math.sin(p)), (0, math.sin(p), math.cos(p)))
    rz = ((math.cos(r), -math.sin(r), 0), (math.sin(r), math.cos(r), 0), (0, 0, 1))

    def mul(a, b):
        return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))

    m = mul(mul(ry, rx), rz)
    cells = [m[i][j] * scale[j] for i in range(3) for j in range(3)]
    return "Transform3D(%s)" % ", ".join(num(c) for c in cells + list(at))


class Scene:
    """Um .tscn em texto."""

    def __init__(self, name, script=None, **props):
        self.ext, self.subs, self.nodes, self.names = {}, {}, [], set()
        self.name = name
        if script:
            props = {"script": self.res(script, "Script"), **props}
        self.nodes.append(('[node name="%s" type="Node3D"]' % name, props))

    def res(self, path, kind="PackedScene"):
        if path not in self.ext:
            self.ext[path] = (kind, "r%d" % (len(self.ext) + 1))
        return 'ExtResource("%s")' % self.ext[path][1]

    def sub(self, key, kind, **props):
        if key not in self.subs:
            self.subs[key] = (kind, props)
        return 'SubResource("%s")' % key

    def node(self, name, parent=".", kind="Node3D", instance=None, paths=(), groups=(), **props):
        if kind == "MeshInstance3D" and name in FLAT:
            props["cast_shadow"] = "0"
        base, i = name, 1
        while (parent, name) in self.names:
            i += 1
            name = "%s%d" % (base, i)
        self.names.add((parent, name))
        head = '[node name="%s"' % name
        if not instance:
            head += ' type="%s"' % kind
        head += ' parent="%s"' % parent
        if paths:
            head += " node_paths=PackedStringArray(%s)" % ", ".join('"%s"' % p for p in paths)
        if groups:
            head += " groups=[%s]" % ", ".join('"%s"' % g for g in groups)
        if instance:
            head += " instance=%s" % self.res(instance)
        self.nodes.append((head + "]", props))
        return name if parent == "." else parent + "/" + name

    def save(self, path):
        lines = ["[gd_scene format=3]", ""]
        for file, (kind, key) in self.ext.items():
            lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, file, key))
        for key, (kind, props) in self.subs.items():
            lines += ["", '[sub_resource type="%s" id="%s"]' % (kind, key)]
            lines += ["%s = %s" % p for p in props.items()]
        for head, props in self.nodes:
            lines += ["", head]
            lines += ["%s = %s" % p for p in props.items()]
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as out:
            out.write("\n".join(lines) + "\n")


class Marks:
    """A tinta do chão: vermelho = letra grande e gasta, verde = linha fina, azul = sombra (branco = nenhuma)."""

    def __init__(self, w, d):
        self.size = (round(w * PX), round(d * PX))
        self.big, self.fine = (Image.new("L", self.size, 0) for _ in range(2))
        self.shade = Image.new("L", self.size, 255)

    def text(self, words, x, z, tall, along="x", fine=False, center=True):
        """`tall` é a altura da letra maiúscula. Ao longo de x lê descendo a tela; de z, subindo."""
        font = ImageFont.truetype(FONT, 400)
        cap = font.getbbox("H")
        size = max(int(400 * tall * PX / (cap[3] - cap[1])), 4)
        font = ImageFont.truetype(FONT, size)
        box = font.getbbox(words)
        img = Image.new("L", (box[2] - box[0] + 4, box[3] - box[1] + 4), 0)
        ImageDraw.Draw(img).text((2 - box[0], 2 - box[1]), words, 255, font)
        if along == "z":
            img = img.rotate(90, expand=True)
        at = (round(x * PX), round(z * PX))
        if center:
            at = (at[0] - img.width // 2, at[1] - img.height // 2)
        layer = self.fine if fine else self.big
        layer.paste(ImageChops.lighter(img, layer.crop((*at, at[0] + img.width, at[1] + img.height))), at)

    def line(self, points, wide=0.06, big=False):
        pen = ImageDraw.Draw(self.big if big else self.fine)
        pen.line([(x * PX, z * PX) for x, z in points], 255, max(round(wide * PX), 1), "curve")

    def frame(self, x, z, w, d, wide=0.06, big=False):
        self.line([(x, z), (x + w, z), (x + w, z + d), (x, z + d), (x, z), (x + w * 0.01, z)], wide, big)

    def poly(self, points, big=True):
        ImageDraw.Draw(self.big if big else self.fine).polygon([(x * PX, z * PX) for x, z in points], 255)

    def hatch(self, x, z, w, d, step=0.34, fine=False):
        """Faixa de listras tortas, a de perigo."""
        area = Image.new("L", (round(w * PX), round(d * PX)), 0)
        pen, high = ImageDraw.Draw(area), area.height
        k = -high
        while k < area.width + high:
            s = step * PX
            pen.polygon([(k, high), (k + s * 0.5, high), (k + s * 0.5 + high, 0), (k + high, 0)], 255)
            k += s
        layer = self.fine if fine else self.big
        at = (round(x * PX), round(z * PX))
        layer.paste(ImageChops.lighter(area, layer.crop((*at, at[0] + area.width, at[1] + area.height))), at)

    def arrow(self, x, z, way, size=1.0):
        """Seta apontando para `way`: (1, 0) é x+, (0, 1) é z+."""
        dx, dz = way
        shape = [(-0.7, -0.17), (0.05, -0.17), (0.05, -0.45), (0.7, 0), (0.05, 0.45), (0.05, 0.17), (-0.7, 0.17)]
        self.poly([(x + size * (a * dx - b * dz), z + size * (a * dz + b * dx)) for a, b in shape])

    def shadow(self, points, soft=0.13, dark=0.72, grow=0.05):
        cx, cz = (sum(p[i] for p in points) / len(points) for i in (0, 1))
        far = max(math.hypot(x - cx, z - cz) for x, z in points)
        k = (far + grow) / far
        img = Image.new("L", self.size, 0)
        ImageDraw.Draw(img).polygon([((cx + (x - cx) * k) * PX, (cz + (z - cz) * k) * PX) for x, z in points],
                                    round(255 * dark))
        img = img.filter(ImageFilter.GaussianBlur(soft * PX))
        self.shade = ImageChops.multiply(self.shade, ImageChops.invert(img))

    def save(self, path):
        Image.merge("RGB", (self.big, self.fine, self.shade)).save(path, optimize=True)


class Room:
    """Uma sala: `at` é o canto de trás no mundo; `doors` são (lado, centro ao longo da parede)."""

    def __init__(self, key, at, w, d, wall, doors, script="res://levels/base/base_room.gd", floor=None, far=FAR,
                 zones=None, wooden=False, outside=None, **props):
        self.key, self.at, self.w, self.d, self.far = key, at, w, d, far
        if wooden:
            props["ground"] = '&"step_wood"'
        self.scene = Scene(key.capitalize(), script, size=vec(w, d), **props)
        self.marks = Marks(w, d)
        # Das paredes baixas, a da frente, só se vê o lado de fora.
        self.wall_skin, self.outside, self.doors, self.floor = wall, outside or wall, doors, dict(floor or {})
        # Pisos diferentes na mesma sala: [((x, z, largura, fundo), ajustes)]. Cada um é uma peça, e a placa
        # de vídeo do celular só aceita oito lâmpadas por peça.
        self.zones = zones or [((0, 0, w, d), {})]
        self.lamps = []
        self.solid = self.scene.node("Solid", kind="StaticBody3D")
        self.spots = self.scene.node("Spots")
        self.look = self.scene.node("Look")
        # Gente fica fora de `Look`: quem sai andando não some quando a sala de onde veio apaga.
        self.people = self.scene.node("People")
        self._shell()

    # ---------- casca ----------

    def cube(self, name, size, at, material, yaw=0.0, parent=None, pitch=0.0, roll=0.0):
        """Caixa pelo centro da base."""
        mesh = self.scene.sub("cube", "BoxMesh")
        return self.scene.node(
            name, parent or self.look, "MeshInstance3D",
            transform=placed((at[0], at[1] + size[1] / 2, at[2]), yaw, tuple(size), pitch, roll), mesh=mesh,
            surface_material_override__0=self.skin(material))

    def skin(self, name):
        path = name if name.startswith("res://") else SURFACE + name + ".tres"
        return self.scene.res(path, "Material" if path.endswith("material.tres") else "ShaderMaterial")

    def block(self, w, d, at, yaw=0.0, tall=3.0):
        """Só colisão: ninguém atravessa."""
        key = "s_%s_%s_%s" % tuple(num(v).replace(".", "_") for v in (w, tall, d))
        shape = self.scene.sub(key, "BoxShape3D", size=vec(w, tall, d))
        self.scene.node("Block", self.solid, "CollisionShape3D", transform=placed((at[0], tall / 2, at[1]), yaw),
                        shape=shape)

    def _runs(self, side):
        """Os pedaços de parede deste lado, sem os vãos das portas."""
        long = self.w if side in "NS" else self.d
        start, end = {"N": (-THICK, long + THICK), "W": (0, long + THICK), "S": (0, long + THICK), "E": (0, long)}[side]
        cuts = sorted(c for s, c in self.doors if s == side)
        for c in cuts:
            yield start, c - DOOR / 2
            start = c + DOOR / 2
        yield start, end

    def _shell(self):
        for side in "NWSE":
            tall = self.far if side in "NW" else NEAR
            for a, b in self._runs(side):
                mid, long = (a + b) / 2, b - a
                if side in "NS":
                    at, size = (mid, 0, -THICK / 2 if side == "N" else self.d + THICK / 2), (long, tall, THICK)
                else:
                    at, size = (-THICK / 2 if side == "W" else self.w + THICK / 2, 0, mid), (THICK, tall, long)
                self.cube("Wall" + side, size, at, self.wall_skin if side in "NW" else self.outside)
                self.block(size[0], size[2], (at[0], at[2]))
        ground = self.scene.sub("ground", "BoxShape3D", size=vec(self.w + 2 * THICK, 1, self.d + 2 * THICK))
        self.scene.node("Ground", self.solid, "CollisionShape3D", transform=placed((self.w / 2, -0.5, self.d / 2)),
                        shape=ground)
        # A parede faz sombra no chão junto dela.
        for pts, soft, dark in (([(-1, -0.5), (self.w + 1, -0.5), (self.w + 1, 0.12), (-1, 0.12)], 0.22, 0.75),
                                ([(-0.5, -1), (0.12, -1), (0.12, self.d + 1), (-0.5, self.d + 1)], 0.22, 0.75),
                                ([(-1, self.d - 0.03), (self.w + 1, self.d - 0.03), (self.w + 1, self.d + 1),
                                  (-1, self.d + 1)], 0.1, 0.5),
                                ([(self.w - 0.03, -1), (self.w + 1, -1), (self.w + 1, self.d + 1),
                                  (self.w - 0.03, self.d + 1)], 0.1, 0.5)):
            self.marks.shadow(pts, soft, dark, 0)
        for side, c in self.doors:
            if self.far > FAR and side in "NW":
                self.cube("Lintel", (DOOR, self.far - FAR, THICK) if side == "N" else (THICK, self.far - FAR, DOOR),
                          (c, FAR, -THICK / 2) if side == "N" else (-THICK / 2, FAR, c), self.wall_skin)
            if side == "N":
                self.prop("door_frame", (c, 0, -THICK / 2), 0, solid=None, shadow=None)
                self._leaves((c, 0, -THICK / 2), 0)
            if side == "W":
                self.prop("door_frame", (-THICK / 2, 0, c), 90, solid=None, shadow=None)
                self._leaves((-THICK / 2, 0, c), 90)

    def _leaves(self, at, yaw):
        """As duas folhas, que correm para dentro da parede quando alguém chega. Não barram ninguém."""
        door = self.scene.node("Door", self.look, transform=placed(at, yaw),
                               script=self.scene.res("res://levels/base/base_door.gd", "Script"))
        self.scene.node("Left", door, instance=PROPS + "door_leaf.glb", transform=placed((-0.65, 0, 0)))
        self.scene.node("Right", door, instance=PROPS + "door_leaf.glb", transform=placed((0.65, 0, 0.0), 0, (-1, 1, 1)))

    # ---------- o que vai dentro ----------

    def prop(self, piece, at, yaw=0.0, scale=1.0, solid=None, shadow="solid", name=None, parent=None, pitch=0.0,
             roll=0.0, soft=0.13, tall=3.0, **props):
        """Peça da base (nome curto) ou qualquer .glb/.tscn (caminho inteiro). `solid` é (largura, fundo)."""
        path = piece if piece.startswith("res://") else PROPS + piece + ".glb"
        name = name or os.path.basename(piece).split(".")[0].replace("-", "_").title().replace("_", "")
        node = self.scene.node(name, parent or self.look, instance=path,
                               transform=placed(at, yaw, scale, pitch, roll), **props)
        if solid:
            self.block(solid[0], solid[1], (at[0], at[2]), yaw, tall)
        foot = solid if shadow == "solid" else shadow
        if foot and not parent:
            self.shade(foot, at, yaw, soft)
        return node

    def shade(self, foot, at, yaw=0.0, soft=0.13, dark=0.72):
        a = math.radians(yaw)
        pts = []
        for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            x, z = sx * foot[0] / 2, sz * foot[1] / 2
            pts.append((at[0] + x * math.cos(a) + z * math.sin(a), at[2] - x * math.sin(a) + z * math.cos(a)))
        self.marks.shadow(pts, soft, dark)

    def lamp(self, at, tint=WARM, energy=1.9, reach=5.4, name="Lamp", **props):
        """Duas lâmpadas no mesmo lugar: a de cor pinta a sala, e a quase branca ilumina só gente. Os agentes
        vestem preto e têm de continuar pretos debaixo do abajur vermelho."""
        self.lamps.append((at, reach))
        # Mesma claridade, em luz linear, com menos cor.
        real = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in tint]
        plain = sum(k * v for k, v in zip((0.2126, 0.7152, 0.0722), real))
        soft = [plain + (v - plain) * TINT_ON_PEOPLE for v in real]
        top = max(soft)
        shown = tuple(12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055 for v in (s / top for s in soft))
        same = dict(light_specular="0.4", omni_range=num(reach), omni_attenuation="1.1")
        self.scene.node(name + "People", self.look, "OmniLight3D", transform=placed(at), light_color=color(shown),
                        light_energy=num(energy * top), **same, light_cull_mask=str(PLAYER + PEOPLE))
        return self.scene.node(name, self.look, "OmniLight3D", transform=placed(at), light_color=color(tint),
                               light_energy=num(energy), **same, light_cull_mask=str(SCENERY), **props)

    def patron(self, tag, doing, at, yaw=0.0, seated=False, lift=0.0, solid=True, name=None, stance=None):
        """Agente de folga; `stance` troca a pose. Quem barra o caminho é a colisão da sala, igual em todas
        as máquinas."""
        kinds = ("TALK", "DRINK", "SMOKE", "PIANO", "BASS", "DRUMS", "SAX", "BARTEND")
        if solid:
            self.block(0.75, 0.75, (at[0], at[2]), yaw)
        self.shade((0.6, 0.6), at, yaw, 0.16, 0.6)
        script = "res://levels/base/loafer.gd" if stance else "res://levels/lobby/patron.gd"
        extra = {"stance": '"%s"' % stance} if stance else {}
        return self.scene.node(name or "Agent" + tag, self.people, transform=placed(at, yaw),
                               script=self.scene.res(script, "Script"), tag='"%s"' % tag,
                               activity=str(kinds.index(doing)), seated="true" if seated else "false",
                               seat_lift=num(lift), solid="false", **extra)

    def figure(self, body, at, yaw, height, pose="idle", pose_at=0.0, material=None, name="Figure", pitch=0.0,
               roll=0.0):
        """Corpo do jogo parado numa pose."""
        props = {"material": self.skin(material)} if material else {}
        return self.scene.node(name, self.look, transform=placed(at, yaw, 1.0, pitch, roll),
                               script=self.scene.res("res://levels/base/still_figure.gd", "Script"),
                               body='"%s"' % body, pose='&"%s"' % pose, pose_at=num(pose_at), height=num(height), **props)

    def spot(self, name, at, title, objects, groups=(), **props):
        """O ponto onde o agente para para usar um objeto."""
        paths = ", ".join('NodePath("../../%s")' % o for o in objects)
        props = {k: ('"%s"' % v if isinstance(v, str) and not v.startswith(("Vector", "true", "false")) else
                     num(v) if isinstance(v, float) else v) for k, v in props.items()}
        return self.scene.node(name, self.spots, "Marker3D", paths=("objects",), groups=groups,
                               transform=placed((at[0], 0, at[1])),
                               script=self.scene.res("res://systems/interact/interact_spot.gd", "Script"),
                               title='"%s"' % title, objects="[%s]" % paths, **props)

    def sign(self, words, at, yaw=0.0, tall=0.34):
        """Letreiro aceso em cima da porta."""
        wide = 0.62 * tall * len(words) + 0.5
        box = self.cube("Sign", (wide, tall + 0.2, 0.14), at, "ferro", yaw)
        a = math.radians(yaw)
        front = (at[0] + 0.085 * math.sin(a), at[1] + (tall + 0.2) / 2, at[2] + 0.085 * math.cos(a))
        self.label(words, front, yaw, tall, (1.0, 0.86, 0.66))
        return box

    def label(self, words, at, yaw=0.0, tall=0.3, tint=(0.9, 0.88, 0.84), pitch=0.0, name="Text", **props):
        """Letra parada no cenário. `tall` é a altura da maiúscula, em metros."""
        return self.scene.node(name, self.look, "Label3D", transform=placed(at, yaw, pitch=pitch),
                               pixel_size=num(tall / 92.0), modulate=color(tint), outline_size="0", text='"%s"' % words,
                               font=self.scene.res("res://ui/style/gas_heavy.ttf", "FontFile"), font_size="128",
                               **props)

    def picture(self, path, at, yaw, w, h, frame, name="Photo", scale=1.0):
        """Foto ou cartaz numa moldura da base. `at` é o meio, na parede; `scale` encolhe os dois juntos."""
        self.prop(frame, at, yaw, scale, shadow=None)
        a = math.radians(yaw)
        front = (at[0] + 0.022 * math.sin(a), at[1], at[2] + 0.022 * math.cos(a))
        key = "pic_" + os.path.basename(path).split(".")[0]
        skin = self.scene.sub(key, "StandardMaterial3D", albedo_texture=self.scene.res(path, "Texture2D"),
                              roughness="0.7")
        self.scene.node(name, self.look, "MeshInstance3D", transform=placed(front, yaw, (scale,) * 3),
                        mesh=self.scene.sub("quad_%d_%d" % (w * 100, h * 100), "QuadMesh", size=vec(w, h)),
                        surface_material_override__0=skin)

    def pipes(self, side, runs, y=2.0, out=0.2, material=None):
        """Cano corrido na parede de trás, com braçadeira a cada 1,6 m."""
        for a, b in runs:
            long, mid = b - a, (a + b) / 2
            at = (mid, y, out) if side == "N" else (out, y, mid)
            turn = 0 if side == "N" else 90
            self.prop("pipe", at, turn, (long, 1, 1), shadow=None)
            count = max(int(long / 1.6), 1)
            for i in range(count):
                k = a + long * (i + 0.5) / count
                self.prop("pipe_clamp", (k, y, out) if side == "N" else (out, y, k), turn, shadow=None)

    def _crowded(self):
        """Avisa se alguém parado em algum canto da sala recebe mais de oito lâmpadas."""
        worst = max((sum(math.dist(at, (x, 0.7, z)) < reach + 0.6 for at, reach in self.lamps), x, z)
                    for x in range(int(self.w) + 1) for z in range(int(self.d) + 1))
        if worst[0] > 8:
            print("LAMPADA DEMAIS EM GENTE", self.key, worst)

    def _ground(self, index, area, floor):
        x, z, w, d = area
        near = sum(math.dist(at, (min(max(at[0], x), x + w), 0, min(max(at[2], z), z + d))) < reach
                   for at, reach in self.lamps)
        if near > 8:
            print("LAMPADA DEMAIS", self.key, area, near)
        plane = self.scene.sub("floor%d" % index, "PlaneMesh", size=vec(w, d))
        look = {"skin": "concrete_floor_worn_001", "tint": (0.366, 0.36, 0.369), "mean": 0.0933, "tile": 3.0,
                "slab": 3.0, **floor}
        props = {"shader": self.scene.res(SURFACE + "piso.gdshader", "Shader")}
        jpg = SURFACE + "%s.jpg"
        for key, path in (("skin", jpg % (look["skin"] + "_cor")), ("relief", jpg % (look["skin"] + "_relevo")),
                          ("plate_skin", jpg % "metal_plate_02_cor"), ("plate_relief", jpg % "metal_plate_02_relevo"),
                          ("stain", jpg % "dirty_concrete_cor"),
                          ("marks", "res://levels/base/rooms/%s_floor.png" % self.key)):
            props["shader_parameter/" + key] = self.scene.res(path, "Texture2D")
        props["shader_parameter/size"] = vec(w, d)
        if len(self.zones) > 1:
            props["shader_parameter/at"] = vec(x, z)
            props["shader_parameter/whole"] = vec(self.w, self.d)
        for key, v in look.items():
            if key == "skin":
                continue
            props["shader_parameter/" + key] = (color(v) if isinstance(v, tuple) and len(v) == 3 else vec(*v)
                                                if isinstance(v, tuple) else num(v))
        paint = self.scene.sub("paint%d" % index, "ShaderMaterial", **props)
        self.scene.node("Floor", self.look, "MeshInstance3D", transform=placed((x + w / 2, 0, z + d / 2)),
                        mesh=plane, surface_material_override__0=paint)

    def save(self):
        folder = os.path.join(HOME, "rooms")
        os.makedirs(folder, exist_ok=True)
        self.marks.save(os.path.join(folder, self.key + "_floor.png"))
        for i, (area, extra) in enumerate(self.zones):
            self._ground(i, area, {**self.floor, **extra})
        self._crowded()
        self.scene.save(os.path.join(folder, self.key + ".tscn"))
        text = os.path.join(folder, self.key + ".tscn")
        body = open(text, encoding="utf-8").read().replace("surface_material_override__0", "surface_material_override/0")
        open(text, "w", encoding="utf-8", newline="\n").write(body)
        print("SALA", self.key, "%.1f x %.1f" % (self.w, self.d), len(self.scene.nodes), "nos")
