class_name StillFigure
extends Node3D
## Um corpo do jogo parado num instante da animação, na altura pedida: estátua, boneco, pelúcia.

@export_file("*.glb", "*.tscn") var body: String = ""
@export var pose: StringName = &"idle"
## Segundo da animação em que congela.
@export var pose_at: float = 0.0
## Altura em metros, medida de pé, sem a pose.
@export var height: float = 1.0
@export var material: Material

var _body: Node3D


func _ready() -> void:
	_body = (load(body) as PackedScene).instantiate() as Node3D
	var skin: Texture2D = _body.get(&"skin") as Texture2D
	_strip()
	add_child(_body)
	for part: MeshInstance3D in _parts():
		BodySkin.wear(part, Color.WHITE, skin if part.name.begins_with("agente") else null)
	_fit()
	_freeze()
	if material:
		paint(material)


## Só o boneco: sem o código que o liga a um agente de verdade, nem o nó que esse código já trazia.
func _strip() -> void:
	var spare: Node = _body.get(&"_tree") as Node
	_body.set_script(null)
	if spare and not spare.is_inside_tree():
		spare.free()


## Pinta tudo com o mesmo material. O que é feito em `ShaderMaterial` ganha, em cada parte, o
## relevo que a própria parte já tinha.
func paint(mat: Material) -> void:
	for part: MeshInstance3D in _parts():
		var own: BaseMaterial3D = part.mesh.surface_get_material(0) as BaseMaterial3D
		var cast: ShaderMaterial = mat as ShaderMaterial
		if cast and own and own.normal_texture:
			cast = cast.duplicate() as ShaderMaterial
			cast.set_shader_parameter(&"relief", own.normal_texture)
		part.material_override = cast if cast else mat


func _parts() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found


func _fit() -> void:
	var top: float = 0.0
	var inside: Transform3D = _body.global_transform.affine_inverse()
	for part: MeshInstance3D in _parts():
		var box: AABB = inside * part.global_transform * part.mesh.get_aabb()
		top = maxf(top, box.end.y)
	if top > 0.01:
		_body.scale = Vector3.ONE * height / top


## Para no instante pedido; o esqueleto parado não custa nada por quadro.
func _freeze() -> void:
	var players: Array[Node] = _body.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player: AnimationPlayer = players[0] as AnimationPlayer
	if player.has_animation(pose):
		player.play(pose)
		player.seek(pose_at, true)
	player.pause()
