class_name MeshFade
extends RefCounted
## Deixa um corpo translúcido trocando o material: a transparência do próprio nó não aparece
## no modo gráfico do jogo.

const KEY: StringName = &"mesh_fade"


## `amount`: 0 inteiro, 1 invisível.
static func put(node: MeshInstance3D, amount: float) -> void:
	var kept: Dictionary = node.get_meta(KEY, {"amount": 0.0})
	if is_equal_approx(kept["amount"], amount):
		return
	for i: int in node.mesh.get_surface_count():
		if not kept.has(i):
			var skin: StandardMaterial3D = node.get_active_material(i) as StandardMaterial3D
			if skin == null:
				continue
			var ghost: StandardMaterial3D = skin.duplicate() as StandardMaterial3D
			ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			kept[i] = {"solid": node.get_surface_override_material(i), "ghost": ghost}
		var pair: Dictionary = kept[i]
		if amount <= 0.0:
			node.set_surface_override_material(i, pair["solid"])
		else:
			(pair["ghost"] as StandardMaterial3D).albedo_color.a = 1.0 - amount
			node.set_surface_override_material(i, pair["ghost"])
	kept["amount"] = amount
	node.set_meta(KEY, kept)
