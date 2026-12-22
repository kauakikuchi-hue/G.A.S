"""Corpo, esqueleto e animações do agente 1 -> agente 2: número e capa.

O "2" vem de tpose.png (a imagem aprovada). A capa é feita aqui, com nove ossos próprios.
Rodar art_source/agente_1/converter_rig.py antes, se as animações mudarem.

    blender -b --factory-startup --python art_source/agente_2/montar.py
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "agente_1")]
sys.dont_write_bytecode = True
import anim_chibi  # noqa: E402
import anim_rifle  # noqa: E402

SOURCE = os.path.join(HERE, "..", "agente_1", "agente_1_rig_godot.glb")
FPS = 60

# tpose.png: pixels por unidade do modelo, coluna do meio e linha do topo do capacete.
SHEET_SCALE, SHEET_MIDDLE, SHEET_TOP = 1291.0, 627.0, 12.0
MODEL_TOP = 0.937

CHAINS = {"L": 0.62, "C": 0.0, "R": -0.62}  # posição de cada fila de ossos na largura
JOINTS = (0.10, 0.40, 0.70, 1.0)  # alturas dos ossos na capa
THICK = 0.011
CELL = 0.62  # lado, em unidades do modelo, de cada quadro da textura da capa
DROP = 0.425  # do pescoço ao joelho
SHADES = ((0.36, 0.72), (0.16, 0.50), (0.03, 0.28), (0.03, 0.17))


def cell_uv(number, across, down):
    """`across` a partir do meio e `down` a partir do alto, em unidades do modelo."""
    x = min(max(0.5 + across / CELL, 0.01), 0.99)
    y = min(max(down / CELL, 0.01), 0.99)
    return (number % 2 + x) / 2, 1 - (number // 2 + y) / 2


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def texel_places(obj, size, margin=3.0):
    """Posição no modelo de cada pixel da textura (com sobra em volta de cada ilha)."""
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers[0].data
    place = np.full((size, size, 3), np.nan)
    depth = np.full((size, size), -np.inf)
    for tri in mesh.loop_triangles:
        corners = [obj.matrix_world @ mesh.vertices[v].co for v in tri.vertices]
        if min(c.z for c in corners) < 0.76 or min(c.y for c in corners) > -0.05:
            continue
        p = np.array([uv[i].uv[:] for i in tri.loops]) * size - 0.5
        low = np.maximum(np.floor(p.min(0) - margin).astype(int), 0)
        high = np.minimum(np.ceil(p.max(0) + margin).astype(int), size - 1)
        a, b = p[1] - p[0], p[2] - p[0]
        area = a[0] * b[1] - a[1] * b[0]
        if abs(area) < 1e-9 or (high < low).any():
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
        dx, dy = x - p[0][0], y - p[0][1]
        w1 = (dx * b[1] - dy * b[0]) / area
        w2 = (a[0] * dy - a[1] * dx) / area
        sides = [np.linalg.norm(p[2] - p[1]), np.linalg.norm(b), np.linalg.norm(a)]
        inside = np.minimum.reduce(
            [w * abs(area) / s for w, s in zip((1 - w1 - w2, w1, w2), sides)]
        )
        inside = np.minimum(inside, 0.0)
        spot = (slice(low[1], high[1] + 1), slice(low[0], high[0] + 1))
        better = (inside > -margin) & (inside > depth[spot])
        c = np.array([v[:] for v in corners])
        found = c[0] + w1[..., None] * (c[1] - c[0]) + w2[..., None] * (c[2] - c[0])
        place[spot][better] = found[better]
        depth[spot][better] = inside[better]
    return place


def change_number(obj, picture=os.path.join(HERE, "tpose.png")):
    image = next(i for i in bpy.data.images if "basecolor" in i.name)
    size = image.size[0]
    pixels = np.array(image.pixels[:]).reshape(size, size, 4)
    place = texel_places(obj, size)
    x, y, z = place[..., 0], place[..., 1], place[..., 2]
    front = (np.abs(x) < 0.062) & (y < -0.05) & (z > 0.80) & (z < 0.935)
    light = pixels[..., :3].mean(-1)
    old = front & (z > 0.819) & (light > 0.21)
    for _ in range(4):  # leva junto a borda borrada do número antigo
        old[1:] |= old[:-1]
        old[:-1] |= old[1:]
        old[:, 1:] |= old[:, :-1]
        old[:, :-1] |= old[:, 1:]
    old &= front & (z > 0.819)
    pixels[old, :3] = np.median(pixels[front & ~old][:, :3], axis=0)

    sheet = bpy.data.images.load(picture)
    wide, tall = sheet.size
    ink = np.array(sheet.pixels[:]).reshape(tall, wide, 4)[..., :3].mean(-1)
    col = np.where(front, SHEET_MIDDLE + x * SHEET_SCALE, 0.0)
    row = np.where(front, tall - 1 - SHEET_TOP - (MODEL_TOP - z) * SHEET_SCALE, 0.0)
    c0, r0 = np.floor(col).astype(int), np.floor(row).astype(int)
    fc, fr = col - c0, row - r0
    glyph = (
        ink[r0, c0] * (1 - fc) * (1 - fr)
        + ink[r0, c0 + 1] * fc * (1 - fr)
        + ink[r0 + 1, c0] * (1 - fc) * fr
        + ink[r0 + 1, c0 + 1] * fc * fr
    )
    alpha = np.where(front, smooth(0.35, 0.75, glyph), 0.0)[..., None]
    pixels[..., :3] = pixels[..., :3] * (1 - alpha) + 0.80 * alpha
    image.pixels = pixels.ravel().tolist()
    image.update()
    image.pack()
    bpy.data.images.remove(sheet)
    print("NUMERO", int(old.sum()), "pixels apagados,", int((alpha > 0.5).sum()), "pintados")


def blur(data, times):
    for _ in range(times):
        for axis in (0, 1):
            data = (data + np.roll(data, 1, axis) + np.roll(data, -1, axis)) / 3
    return data


def net_cell(size, seed, start, tip):
    """Um pedaço de rede torta. Escuro onde a camada de cima cobre, claro nas pontas."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size] / size  # y = 0 é o alto da capa
    bend = [blur(rng.normal(size=(size, size)), 60) for _ in range(4)]
    bend = [b / b.std() for b in bend]
    a = np.abs(((x * 8 + y * 6.2 + 0.07 * bend[0]) % 1) - 0.5) * 2
    b = np.abs(((x * 8 - y * 6.2 + 0.07 * bend[1]) % 1) - 0.5) * 2
    wide = 0.62 + 0.05 * bend[2]
    cord = np.maximum(smooth(wide, wide + 0.2, a), smooth(wide, wide + 0.2, b))
    strands = blur(rng.normal(size=(size, size)), 1)
    for _ in range(5):  # fiapos de pano na vertical
        strands = (strands + np.roll(strands, 1, 0) + np.roll(strands, 3, 0)) / 3
    strands /= strands.std()
    shade = 0.50 + 0.62 * smooth(start, tip, y)
    tone = (0.155 + 0.095 * cord + 0.012 * strands + 0.012 * bend[3]) * shade
    return tone, cord * 5.0 + 0.6 * strands


def net_material():
    """Textura única da capa: quatro quadros, um por camada (três nas costas e a gola)."""
    cell = 512
    tone, height = np.zeros((2 * cell, 2 * cell)), np.zeros((2 * cell, 2 * cell))
    for n, (start, tip) in enumerate(SHADES):
        spot = (slice(n // 2 * cell, (n // 2 + 1) * cell), slice(n % 2 * cell, (n % 2 + 1) * cell))
        tone[spot], height[spot] = net_cell(cell, n + 2, start, tip)
    tone, height = tone[::-1], height[::-1]  # no Blender a primeira linha é a de baixo
    size = 2 * cell
    color = np.dstack([tone, tone * 1.02, tone, np.ones_like(tone)])
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    normal = np.dstack([-dx, -dy, np.ones_like(dx)])
    normal = normal / np.linalg.norm(normal, axis=-1, keepdims=True) * 0.5 + 0.5
    normal = np.dstack([normal, np.ones_like(dx)])

    material = bpy.data.materials.new("capa")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.95
    shader.inputs["Metallic"].default_value = 0.0
    made = []
    for name, data, space in (("capa_cor", color, "sRGB"), ("capa_relevo", normal, "Non-Color")):
        image = bpy.data.images.new(name, size, size)
        image.colorspace_settings.name = space
        image.pixels = data.ravel().tolist()
        image.pack()
        node = nodes.new("ShaderNodeTexImage")
        node.image = image
        made.append(node)
    links.new(made[0].outputs["Color"], shader.inputs["Base Color"])
    bump = nodes.new("ShaderNodeNormalMap")
    links.new(made[1].outputs["Color"], bump.inputs["Color"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return material


def drape(u, v, lift=0.0):
    """Ponto da capa nas costas: u de -1 a 1 na largura, v de 0 (pescoço) a 1 (joelho)."""
    half = 0.112 + 0.128 * v**0.85
    lift *= min(0.2 + 3.2 * v, 1.0)  # no pescoço as camadas se juntam, debaixo da gola
    back = 0.132 + 0.052 * v + 0.010 * math.sin(u * 8.5 + 0.6) * v
    curve = 0.050 + 0.035 * v
    return Vector((u * half * (1 + lift), back - curve * u * u + lift, 0.585 - DROP * v))


def tatter(column, big, seed):
    """Pontas largas e desiguais na barra: uma para baixo, outra para cima."""
    uneven = 0.5 + 0.5 * math.sin(column * 2.3 + seed * 1.9)
    return big * (0.65 + 0.6 * uneven) if column % 2 else -0.25 * big * uneven


def sheet(name, columns, rows, place, material):
    """Grade de pontos -> pano grosso. `place(i, j)` devolve ponto, uv e pesos por osso."""
    verts, uvs, weights, faces = [], [], [], []
    for j in range(rows + 1):
        for i in range(columns + 1):
            point, uv, weight = place(i, j)
            verts.append(point)
            uvs.append(uv)
            weights.append(weight)
    for j in range(rows):
        for i in range(columns):
            a = j * (columns + 1) + i
            faces.append((a, a + 1, a + columns + 2, a + columns + 1))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for index, weight in enumerate(weights):
        for bone, value in weight.items():
            if value > 0.001:
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                group.add([index], value, "REPLACE")
    return obj


def thicken(obj, thick, up):
    """Dá espessura para fora. `up` diz para que lado é fora no meio da peça."""
    mesh = obj.data
    middle = mesh.polygons[len(mesh.polygons) // 2]
    if middle.normal.dot(up) < 0:
        mesh.flip_normals()
    solid = obj.modifiers.new("grosso", "SOLIDIFY")
    solid.thickness, solid.offset, solid.use_even_offset = thick, 1.0, False
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=solid.name)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    obj.data.set_sharp_from_angle(angle=math.radians(50))


def cape_weights(u, v):
    """Largura divide entre as três filas; altura, entre as costas e os três ossos da fila."""
    side = min(abs(u) / CHAINS["L"], 1.0)
    share = {"C": 1 - side, "L" if u > 0 else "R": side}
    down = {}
    first = JOINTS[0]
    if v <= first:
        down[0] = 1.0
    else:
        reach = (v - first) / (JOINTS[1] - first)  # 0 = primeira junta
        lower = min(int(reach), 2)
        blend = float(smooth(0.0, 1.0, reach - lower)) if reach < 3 else 1.0
        down[lower] = 1 - blend
        down[min(lower + 1, 3)] = blend
    result = {}
    for level, value in down.items():
        for chain, part in share.items():
            bone = f"Cape_{chain}{level}" if level else "Spine02"
            result[bone] = result.get(bone, 0) + value * part
    return result


def make_cape(body, material):
    parts = []
    # De baixo para cima, como telhas: cada camada cobre o começo da de baixo.
    layers = ((0.02, 0.86, 9, 0.0, 0.17, 1.0), (0.02, 0.53, 6, 0.017, 0.15, 0.98))
    layers += ((0.0, 0.23, 3, 0.034, 0.13, 0.95),)
    columns = 12
    for number, (start, end, rows, lift, big, wide) in enumerate(layers):

        def place(i, j, start=start, end=end, rows=rows, lift=lift, big=big, wide=wide, n=number):
            u = i / columns * 2 - 1
            v = start + (end - start) * j / rows
            if j == rows:
                v += tatter(i + n, big, n)
            if i in (0, columns) and 0 < j < rows:  # lateral rasgada também
                u *= 1.13 if (j + n) % 2 else 0.93
            point = drape(u * wide, v, lift)
            return point, cell_uv(n, point.x, v * DROP + 0.01), cape_weights(u, v)

        layer = sheet(f"capa_{number}", columns, rows, place, material)
        thicken(layer, THICK, Vector((0, 1, 0.2)))
        parts.append(layer)
    parts.append(make_mantle(body, material))
    return parts


def make_mantle(body, material):
    """Gola sobre os ombros, aberta no peito. Os pesos vêm do uniforme logo abaixo."""
    tree, near = body
    columns, rows, center = 24, 4, Vector((0.002, 0.012, 0))

    def place(i, j):
        angle = math.radians(-146 + 292 * i / columns)  # 0 = costas
        away = abs(math.sin(angle))
        behind = max(math.cos(angle), 0.0)
        ahead = max(-math.cos(angle), 0.0)
        outer = 0.130 + 0.048 * behind - 0.002 * ahead + 0.022 * away * (1 - ahead) ** 2
        t = j / rows
        radius = 0.074 + (outer - 0.074) * t
        if j == rows:
            radius += tatter(i, 0.030 if behind > 0.35 else 0.014, 3)
        point = center + Vector((math.sin(angle), math.cos(angle), 0)) * radius
        fall = max(radius - 0.095, 0.0)
        point.z = 0.606 - 0.45 * fall - 3.2 * behind * fall**1.6
        hit = tree.ray_cast(Vector((point.x, point.y, 0.612)), Vector((0, 0, -1)))[0]
        if hit and hit.z > 0.5:
            point.z = max(point.z, hit.z + 0.005)
        weight = near(point)
        spine = min(behind * 1.3, 1.0)
        weight = {bone: value * (1 - spine) for bone, value in weight.items()}
        weight["Spine02"] = weight.get("Spine02", 0) + spine
        return point, cell_uv(3, (i / columns - 0.5) * 0.6, radius - 0.06), weight

    mantle = sheet("capa_gola", columns, rows, place, material)
    thicken(mantle, THICK, Vector((0, 0.3, 1)))
    return mantle


def add_bones(rig):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones, back = rig.data.edit_bones, rig.matrix_world.inverted()
    for chain, u in CHAINS.items():
        previous = bones["Spine02"]
        for level in range(3):
            bone = bones.new(f"Cape_{chain}{level + 1}")
            bone.head = back @ drape(u, JOINTS[level])
            bone.tail = back @ drape(u, JOINTS[level + 1])
            bone.parent = previous
            previous = bone
    bpy.ops.object.mode_set(mode="OBJECT")


def body_weights(obj):
    """Pesos do vértice do uniforme mais perto, sem a cabeça nem as mãos."""
    from mathutils.kdtree import KDTree

    names = [g.name for g in obj.vertex_groups]
    keep = ("Spine", "Waist", "Clavicle", "Upperarm")
    picked = []
    for vertex in obj.data.vertices:
        found = {names[g.group]: g.weight for g in vertex.groups if g.weight > 0.01}
        good = {b: w for b, w in found.items() if any(k in b for k in keep)}
        if sum(good.values()) > 0.7:
            total = sum(good.values())
            picked.append((obj.matrix_world @ vertex.co, {b: w / total for b, w in good.items()}))
    tree = KDTree(len(picked))
    for index, (point, _) in enumerate(picked):
        tree.insert(point, index)
    tree.balance()

    def near(point):
        result = {}
        found = tree.find_n(point, 6)
        total = sum(1 / (d + 0.004) for _, _, d in found)
        for _, index, distance in found:
            for bone, weight in picked[index][1].items():
                share = weight / (distance + 0.004) / total
                result[bone] = result.get(bone, 0) + share
        return result

    return near


def rifle_moves(rig, moves=None):
    """Troca as animações do agente 1 pelas do rifle. Da morte, fica o corpo."""
    old = next(a for a in bpy.data.actions if a.name.startswith("death"))
    rig.animation_data.action, rig.animation_data.action_slot = old, old.slots[0]
    death = []
    for frame in range(int(old.frame_range[1]) + 1):
        bpy.context.scene.frame_set(frame)
        death.append(
            {
                b.name: [b.matrix_basis.to_translation(), b.matrix_basis.to_quaternion()]
                for b in rig.pose.bones
            }
        )
    rig.animation_data.action = None
    for track in list(rig.animation_data.nla_tracks):
        rig.animation_data.nla_tracks.remove(track)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    body = anim_chibi.Body(rig)
    anim_rifle.lay_rifle(body, death)
    anim_chibi.write(rig, "death", death)
    for name, make in (moves or anim_rifle.MADE).items():
        anim_chibi.write(rig, name, make(body))
    for (name, side), (miss, frame) in anim_rifle.errors.items():
        print(f"  aviso: {name}, quadro {frame}: a mão {side} não alcança por {miss:.3f}")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=SOURCE, disable_bone_shape=True)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    suit = max(meshes, key=lambda o: len(o.data.vertices))
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()

    change_number(suit)
    surface = BVHTree.FromPolygons(
        [suit.matrix_world @ v.co for v in suit.data.vertices],
        [p.vertices[:] for p in suit.data.polygons],
    )
    near_weights = body_weights(suit)
    add_bones(rig)
    rifle_moves(rig)
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    extras = make_cape((surface, near_weights), net_material())

    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in extras:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = extras[0]
    bpy.ops.object.join()
    cape = extras[0]
    cape.name = cape.data.name = "capa"
    cape.parent = rig
    cape.modifiers.new("Armature", "ARMATURE").object = rig
    for obj in meshes:
        obj.name = obj.name.replace("agente_1", "agente_2")

    total = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            obj.data.calc_loop_triangles()
            total += len(obj.data.loop_triangles)
            print("PECA", obj.name, len(obj.data.loop_triangles), "triangulos")
    print("TOTAL", total)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(HERE, "agente_2_rig_godot.glb"),
        export_format="GLB",
        export_image_format="JPEG",
        export_image_quality=92,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_optimize_animation_size=True,
    )


if __name__ == "__main__":
    main()
