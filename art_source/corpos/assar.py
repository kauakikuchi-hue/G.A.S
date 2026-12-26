"""Corpo do jogo -> mapas de medida no espaço da textura: posição, normal, bordas, oclusão e partes.

É o primeiro passo de `pintar.py`. Não muda o jogo: grava <nome>.npz na pasta de trabalho.

    blender -b --factory-startup --python art_source/corpos/assar.py -- <corpo.glb> <saida.npz> [lado]
"""

import sys

import bpy
import numpy as np

source, out, *rest = sys.argv[sys.argv.index("--") + 1 :]
SIZE = int(rest[0]) if rest else 1024

# Palavras nos nomes dos ossos -> parte do corpo.
PARTS = {
    "hand": ("Hand", "Index", "Mid", "Ring", "Pinky", "Thumb"),
    "foot": ("Foot", "Toe"),
    "head": ("Head", "Eye", "Facial", "Neck"),
    "leg": ("Thigh", "Calf", "Knee"),
    "arm": ("arm", "Elbow", "Clavicle"),
    "torso": ("Spine", "Waist", "Pelvis", "Hip", "Root"),
}
KEYS = ["head", "hand", "foot", "arm", "torso", "leg"]


def part_of(bone):
    for part, words in PARTS.items():
        if any(word in bone for word in words):
            return part
    return "torso"


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
if rig:
    rig.data.pose_position = "REST"
body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
for obj in list(bpy.data.objects):
    if obj.type == "MESH" and obj != body:
        bpy.data.objects.remove(obj)
mesh = body.data

# Quanto cada vértice pertence a cada parte.
names = {g.index: g.name for g in body.vertex_groups}
weight = np.zeros((len(mesh.vertices), len(KEYS)))
for vertex in mesh.vertices:
    for group in vertex.groups:
        weight[vertex.index, KEYS.index(part_of(names[group.group]))] += group.weight
weight /= np.maximum(weight.sum(1, keepdims=True), 1e-6)
for name, columns in (("reg1", weight[:, :3]), ("reg2", weight[:, 3:])):
    paint = mesh.attributes.new(name, "FLOAT_COLOR", "POINT")
    full = np.concatenate([columns, np.ones((len(columns), 1))], 1).astype(np.float32)
    paint.data.foreach_set("color", full.ravel())

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.use_denoising = False
scene.render.bake.margin = 10
scene.view_settings.view_transform = "Raw"

material = bpy.data.materials.new("assar")
material.use_nodes = True
tree = material.node_tree
tree.nodes.clear()
add, link = tree.nodes.new, tree.links.new
output, light = add("ShaderNodeOutputMaterial"), add("ShaderNodeEmission")
link(light.outputs[0], output.inputs[0])
target = add("ShaderNodeTexImage")
tree.nodes.active = target
geometry = add("ShaderNodeNewGeometry")
hollow = add("ShaderNodeAmbientOcclusion")
hollow.samples = 8
hollow.inputs["Distance"].default_value = 0.09
bevel = add("ShaderNodeBevel")
bevel.samples = 8
bevel.inputs["Radius"].default_value = 0.007
sharp = add("ShaderNodeVectorMath")
sharp.operation = "DOT_PRODUCT"
link(bevel.outputs[0], sharp.inputs[0])
link(geometry.outputs["Normal"], sharp.inputs[1])
edge = add("ShaderNodeCombineXYZ")
link(sharp.outputs["Value"], edge.inputs[0])
link(geometry.outputs["Pointiness"], edge.inputs[1])
link(hollow.outputs["AO"], edge.inputs[2])
first, second = add("ShaderNodeAttribute"), add("ShaderNodeAttribute")
first.attribute_name, second.attribute_name = "reg1", "reg2"

for slot in body.material_slots:
    slot.material = material
bpy.context.view_layer.objects.active = body
for obj in bpy.data.objects:
    obj.select_set(obj == body)
maps = {
    "pos": geometry.outputs["Position"],
    "nor": geometry.outputs["Normal"],
    "edge": edge.outputs[0],
    "reg1": first.outputs["Color"],
    "reg2": second.outputs["Color"],
}
found = {}
for name, socket in maps.items():
    image = bpy.data.images.new(name, SIZE, SIZE, alpha=False, float_buffer=True)
    image.colorspace_settings.name = "Non-Color"
    target.image = image
    for old in list(light.inputs[0].links):
        tree.links.remove(old)
    link(socket, light.inputs[0])
    scene.cycles.samples = 32 if name == "edge" else 1
    bpy.ops.object.bake(type="EMIT")
    pixels = np.empty(SIZE * SIZE * 4, np.float32)
    image.pixels.foreach_get(pixels)
    found[name] = pixels.reshape(SIZE, SIZE, 4)[::-1, :, :3].astype(np.float16)
np.savez_compressed(out, **found)
print("ASSADO", source, out)
