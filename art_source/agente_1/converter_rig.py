"""agente_1_rig.glb (Tripo, meshopt) -> agente_1_rig_godot.glb, que o Godot abre.

    blender -b --factory-startup --python art_source/agente_1/converter_rig.py
"""

import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "agente_1_rig.glb"), disable_bone_shape=True)
bpy.ops.export_scene.gltf(
    filepath=os.path.join(HERE, "agente_1_rig_godot.glb"),
    export_format="GLB",
    export_animations=False,
)
