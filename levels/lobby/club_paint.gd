class_name ClubPaint
extends RefCounted
## Veste os móveis do clube e do balcão com material de verdade: laca preta na madeira, veludo na
## cortina e vidro roxo e vermelho nas garrafas. As peças vêm do Blender só com cor.

const LACQUER: Texture2D = preload("res://levels/surface/laca.jpg")
const VELVET: Texture2D = preload("res://levels/surface/veludo.jpg")
const BOTTLES: Texture2D = preload("res://levels/lobby/props/garrafas.png")
## As madeiras, pelo nome do material nas peças.
const WOODS: Array[String] = ["madeira", "madeira_clara", "madeira_escura"]
## A laca é cinza médio: clareia o tanto que ela escurece.
const LIFT: float = 4.6

static var _made: Dictionary[String, StandardMaterial3D] = {}


static func dress(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if part.mesh == null:
			continue
		for i: int in part.mesh.get_surface_count():
			var old: StandardMaterial3D = part.mesh.surface_get_material(i) as StandardMaterial3D
			if old:
				_wear(part, i, old)


static func _wear(part: MeshInstance3D, index: int, old: StandardMaterial3D) -> void:
	var id: String = old.resource_name
	if id in WOODS or id == "veludo" or id == "colormap":
		if not _made.has(id):
			_made[id] = _make(id, old)
		part.set_surface_override_material(index, _made[id])


static func _make(id: String, old: StandardMaterial3D) -> StandardMaterial3D:
	var mat: StandardMaterial3D = old.duplicate() as StandardMaterial3D
	if id == "colormap":
		mat.albedo_texture = BOTTLES
		mat.roughness = 0.25
		return mat
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_triplanar_sharpness = 8.0
	if id == "veludo":
		mat.albedo_texture = VELVET
		mat.albedo_color = Color.WHITE
		mat.uv1_scale = Vector3.ONE * 0.6
	else:
		var tone: Color = old.albedo_color.srgb_to_linear() * LIFT
		mat.albedo_color = Color(tone.r, tone.g, tone.b).linear_to_srgb()
		mat.albedo_texture = LACQUER
		mat.uv1_scale = Vector3.ONE * 0.8
	return mat
