class_name BodySqueeze
extends RefCounted
## Solta quem entalou. Primeiro passa pelos colegas um instante, nunca pela parede. Se a
## parede ainda segura, um corpo largo se espreme até chegar a um lugar com folga.

const JAM_FRAMES: int = 30
const EVERYONE: int = 7
const WALLS_ONLY: int = 1
const STILL: float = 0.004
## Largura espremida: cabe numa fresta de um quadrado.
const THIN: float = 0.9

var _jammed: int = 0
var _loose_left: int = 0
var _tight: bool = false


## Chamado depois do `move_and_slide`. `busy`: um golpe é dono da colisão agora.
func update(
	body: CharacterBody3D, shape: CollisionShape3D, wanted: Vector3, before: Vector3, busy: bool
) -> void:
	if _loose_left > 0:
		_loose_left -= 1
		if _loose_left == 0 and not busy:
			body.collision_mask = EVERYONE
	if _tight and PathGrid.current.has_room(PathGrid.tile_of(body.global_position)):
		_tight = false
		shape.scale = Vector3.ONE
	var stopped: bool = wanted.length() > 0.5 and before.distance_to(body.global_position) < STILL
	_jammed = _jammed + 1 if stopped else 0
	if _jammed < JAM_FRAMES:
		return
	_jammed = 0
	if _loose_left > 0 and body.is_on_wall():
		_squeeze(body, shape)
	# Um quadro a mais que o entalo: a segunda contagem termina com ele ainda solto.
	_loose_left = JAM_FRAMES + 1
	body.collision_mask = WALLS_ONLY


func is_tight() -> bool:
	return _tight


func _squeeze(body: CharacterBody3D, shape: CollisionShape3D) -> void:
	var box: BoxShape3D = shape.shape as BoxShape3D
	if box == null or PathGrid.current == null:
		return
	if PathGrid.current.has_room(PathGrid.tile_of(body.global_position)):
		return
	_tight = true
	shape.scale = Vector3(minf(THIN / box.size.x, 1.0), 1.0, minf(THIN / box.size.z, 1.0))
