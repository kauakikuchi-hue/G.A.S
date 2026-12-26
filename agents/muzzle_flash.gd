class_name MuzzleFlash
extends Node3D
## Clarão na boca do cano: duas folhas de fogo cruzadas por três quadros. Só o tiro de quem é
## comandado por gente acende luz.

const FRAMES: int = 3
const SIZE: Vector2 = Vector2(0.34, 0.52)
const COLOR: Color = Color(1.0, 0.92, 0.66)
const ALLY_SCALE: float = 0.55

var bright: bool = true

var _left: int = FRAMES
var _light: OmniLight3D


static func lit(by_player: bool) -> MuzzleFlash:
	var flash: MuzzleFlash = MuzzleFlash.new()
	flash.bright = by_player
	return flash


func _ready() -> void:
	for roll: float in [0.0, PI * 0.5]:
		var leaf: MeshInstance3D = FxArt.stroke(FxArt.FLASH, COLOR)
		leaf.basis = (Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(SIZE.x, 1.0, SIZE.y)))
		leaf.position.z = -SIZE.y * 0.5
		add_child(leaf)
	if not bright:
		scale = Vector3.ONE * ALLY_SCALE
		return
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.light_energy = 2.5
	_light.omni_range = 3.0
	add_child(_light)


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()
		return
	scale = Vector3.ONE * (1.0 if bright else ALLY_SCALE) * float(_left) / FRAMES
	if _light:
		_light.light_energy *= 0.5
