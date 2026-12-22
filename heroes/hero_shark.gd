class_name HeroShark
extends Hero
## Na água, some e salta por cima do vilão como um golfinho; a cada cinco saltos, morde e o
## deixa atordoado. No seco, corre e bate de vez em quando.

enum Mode { SWIM, LEAP, BITE }

const LEAP_HEIGHT: float = 3.2
const REACH: float = 4.6
const HIT_RADIUS: float = 3.0

var leaps: int = 0

var _mode: Mode = Mode.SWIM
var _frame: int = 0
var _bite_wait: int = 0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _fin: MeshInstance3D = MeshInstance3D.new()


func _ready() -> void:
	super()
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = Vector3(0.12, 0.7, 0.8)
	mesh.left_to_right = 0.5
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = data.color
	mesh.material = mat
	_fin.mesh = mesh
	_fin.position.y = 0.3
	_fin.visible = false
	add_child(_fin)


func _act(delta: float) -> void:
	_bite_wait = maxi(_bite_wait - 1, 0)
	if _mode == Mode.BITE:
		_bite()
	elif fight.director.has_water() or _mode == Mode.LEAP:
		_dolphin()
	else:
		_fight_dry(delta)


func celebrate() -> void:
	super()
	_fin.visible = false
	_body.visible = true
	_body.rotation.x = 0.0


## A barbatana mostra por onde ele vem; o salto passa por cima do vilão.
func _dolphin() -> void:
	_frame += 1
	if _mode == Mode.SWIM:
		_body.visible = false
		_fin.visible = true
		if _frame == 1:
			_side = -_side
			_from = _around(_side)
		global_position = global_position.lerp(_from, 0.09)
		var ahead: Vector3 = _from - global_position
		if ahead.length() > 0.05:
			_fin.rotation.y = atan2(-ahead.x, -ahead.z)
		if _frame >= data.swim_frames:
			_start_leap()
		return
	var t: float = float(_frame) / data.leap_frames
	global_position = _from.lerp(_to, t)
	_body.position.y = LEAP_HEIGHT * sin(PI * t)
	_body.rotation.x = lerpf(0.7, -0.9, t)
	if _frame == data.leap_frames / 2:
		_strike_from_above()
	if _frame >= data.leap_frames and _mode == Mode.LEAP:
		_splash()
		_mode = Mode.SWIM
		_frame = 0
		_body.position.y = 0.0


func _start_leap() -> void:
	_from = global_position
	_to = villain.global_position * 2.0 - _from
	_to = PathGrid.current.free_spot(villain.global_position, _to) if PathGrid.current else _to
	_to.y = 0.0
	_mode = Mode.LEAP
	_frame = 0
	_body.visible = true
	_fin.visible = false
	var dir: Vector3 = _to - _from
	_body.rotation.y = atan2(-dir.x, -dir.z)
	_play("leap")
	_splash()


func _strike_from_above() -> void:
	var off: Vector3 = villain.global_position - global_position
	off.y = 0.0
	if off.length() > HIT_RADIUS:
		return
	leaps += 1
	_hit_villain(data.strike)
	if leaps >= data.leaps_to_bite and _bite_wait == 0:
		leaps = 0
		_mode = Mode.BITE
		_frame = 0
		villain.pin(data.bite_frames)
		GasFx.ring(get_parent(), villain.global_position, 3.0, data.accent)


## Agarrado no vilão, sacudindo.
func _bite() -> void:
	_frame += 1
	var up: float = villain.stats.body_size.y * 0.55
	global_position = Vector3(villain.global_position.x, 0.0, villain.global_position.z)
	_body.position.y = up + 0.12 * sin(_frame * 0.8)
	_body.rotation.x = -0.9
	_body.rotation.y += 0.25 * sin(_frame * 0.5)
	_play("bite")
	if _frame % 40 == 0:
		HitSpark.spawn(get_parent(), global_position + Vector3.UP * up, data.accent, 1.2)
		_quake(0.15)
	if _frame >= data.bite_frames:
		_bite_wait = data.bite_wait
		_mode = Mode.SWIM
		_frame = 0
		_body.rotation.x = 0.0
		_body.position.y = 0.0


func _fight_dry(delta: float) -> void:
	_frame = 0
	_fin.visible = false
	_body.visible = true
	_body.rotation.x = 0.0
	_body.position.y = 0.0
	if _wait > 0:
		if _run_to(_around(_side), data.speed * 0.5, 0.6, delta):
			_play("idle")
			_look(villain.global_position - global_position)
		return
	if _run_to(villain.global_position, data.speed, 1.8, delta):
		_play("strike")
		_hit_villain(data.strike)
		_wait = data.strike_wait
		_side = -_side


func _around(side: float) -> Vector3:
	var angle: float = side * 1.1 + leaps * 0.9
	var spot: Vector3 = villain.global_position + Vector3.RIGHT.rotated(Vector3.UP, angle) * REACH
	spot.y = 0.0
	return PathGrid.current.free_spot(villain.global_position, spot) if PathGrid.current else spot


func _splash() -> void:
	GasFx.ring(get_parent(), global_position, 1.8, ShopStand.TECH)
	GasFx.ring(get_parent(), global_position, 1.1, Color(1.0, 1.0, 1.0, 0.8))
