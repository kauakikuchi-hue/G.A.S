class_name FrontCamera
extends Camera3D
## Sai da vista do mapa, sem corte, e para de frente para alguém. Volta pelo mesmo caminho.
## Só enfeite: roda com o jogo parado e nenhuma regra depende dela.

const TRAVEL: float = 0.8
const RETURN: float = 0.36
## A vista do mapa não tem perspectiva; de longe e com a lente fechada, quase não se nota a troca.
const MAP_FOV: float = 9.0
const DEPTH: float = 45.0
## Balanço de quem segura a câmera.
const SWAY: float = 0.012

var _from: Camera3D
var _eye: Transform3D
var _reach: float = 1.0
var _final_fov: float = 40.0
var _way: float = 0.0
var _leaving: bool = false
var _time: float = 0.0


## `eye` é o lugar de chegada; `reach`, a distância dali até quem é filmado.
func fly(from: Camera3D, eye: Transform3D, reach: float, lens: float) -> void:
	_from = from
	_eye = eye.orthonormalized()
	_reach = reach
	_final_fov = lens
	process_mode = Node.PROCESS_MODE_ALWAYS
	_place(0.0 if _from else 1.0)
	_way = 0.0 if _from else 1.0
	make_current()


func leave() -> void:
	_leaving = true


func is_there() -> bool:
	return _way >= 1.0


func _process(delta: float) -> void:
	_time += delta
	if _leaving:
		_way = move_toward(_way, 0.0, delta / RETURN)
		if _way <= 0.0:
			if is_instance_valid(_from):
				_from.make_current()
			queue_free()
			return
	else:
		_way = move_toward(_way, 1.0, delta / TRAVEL)
	_place(_ease(_way))


## Arranca devagar e assenta mais devagar ainda.
static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - smoothstep(0.0, 1.0, t), 1.6)


func _place(t: float) -> void:
	var subject: Vector3 = _eye.origin - _eye.basis.z * _reach
	var tall: float = 2.0 * _reach * tan(deg_to_rad(_final_fov) * 0.5)
	var point: Vector3 = subject
	var facing: Quaternion = _eye.basis.get_rotation_quaternion()
	if is_instance_valid(_from) and t < 1.0:
		var ground: Plane = Plane(Vector3.UP, subject.y)
		var ahead: Vector3 = -_from.global_basis.z
		var start: Variant = ground.intersects_ray(_from.global_position, ahead)
		if start != null:
			point = (start as Vector3).lerp(subject, t)
		facing = _from.global_basis.get_rotation_quaternion().slerp(facing, t)
		tall = exp(lerpf(log(_from.size), log(tall), t))
	fov = lerpf(MAP_FOV, _final_fov, t)
	var away: float = tall * 0.5 / tan(deg_to_rad(fov) * 0.5)
	near = maxf(away - DEPTH, 0.05)
	far = away + DEPTH * 2.0
	var sway: Vector3 = Vector3(sin(_time * 0.7), 0.6 * sin(_time * 1.1), 0.0)
	var turn: Basis = Basis(facing)
	global_transform = Transform3D(turn, point + turn.z * away + turn * sway * SWAY * t)
