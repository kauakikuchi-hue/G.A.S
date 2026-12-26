class_name HeroShark
extends Hero
## Onde ele luta há água: em andar seco, chega arrebentando um cano e alaga tudo. Mergulha, some, e
## só a barbatana mostra por onde vem; salta por cima do alvo como um golfinho, fere quem está
## embaixo e volta para a água do outro lado. A cada cinco saltos, morde e prende.

enum Mode { SWIM, LEAP, BITE }

const LEAP_HEIGHT: float = 3.6
const REACH_OUT: float = 5.0
const HIT_RADIUS: float = 2.2
## Fração do salto em que ele deixa a água e em que volta a tocar nela.
const WATER_LEVEL: float = 0.022
const LOW: float = 1.15
const FLOOD_SPEED: float = 0.0006
## Meio do corpo, por onde ele gira no ar.
const PIVOT: float = 1.0
## A saída: fração dela em que ele se agacha, ponto do arco em que os pés deixam o chão e distância.
const CROUCH: float = 0.28
const TAKEOFF: float = 0.065
const EXIT_OUT: float = 3.4
## A mordida: onde fica a boca no modelo parado, quanto ele deita e quanto o corpo todo oscila.
const MOUTH: Vector3 = Vector3(0.0, 0.87, 0.1)
const BITE_PITCH: float = -1.2
const BITE_SWING: float = 0.28
## Quadros da água até o pescoço, de uma serrada à outra, e o quanto antes da nuca ele crava.
const POUNCE: int = 14
const SAW_FRAMES: int = 12
const BITE_SHORT: float = 0.16
## Para soltar, passa por cima do alvo: entra no arco neste ponto, em tantos quadros.
const VAULT: float = 0.12
const VAULT_FRAMES: int = 10

var leaps: int = 0

var _mode: Mode = Mode.SWIM
var _frame: int = 0
var _bite_wait: int = 0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _struck: Array[EnemyCube] = []
var _fin: MeshInstance3D
var _skeleton: Skeleton3D
var _bitten: EnemyBoss
var _prey_body: EnemyModel
## De que lado ele morde, e a pose de onde ele se solta.
var _bite_yaw: float = 0.0
var _held: Transform3D
var _loose: int = 0
var _flood: float = 0.0
var _floods: bool = false


func _ready() -> void:
	super()
	_fin = HeroFx.fin(data.color.darkened(0.35))
	_fin.scale = Vector3.ONE * 1.25
	_fin.visible = false
	add_child(_fin)
	if _model:
		_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_anim.mixer_applied.connect(_hang_on)


func celebrate() -> void:
	super()
	_surface()


func _is_busy() -> bool:
	return _mode != Mode.SWIM


func _physics_process(delta: float) -> void:
	super(delta)
	if _floods and _flood < WATER_LEVEL:
		_flood = minf(_flood + FLOOD_SPEED, WATER_LEVEL)
		director.map.set_water(_flood)


## O pouso arrebenta o encanamento, e a água toma o andar.
func _land() -> void:
	super()
	WaterBurst.plunge(get_parent(), global_position, Vector3.ZERO, 1.15)
	Sfx.once(self, &"meteor_hit", -12.0)
	if not director.has_water() and director.has_big_threat():
		_floods = true
		WaterPipe.burst(get_parent(), global_position + Shop.SCREEN_RIGHT * 1.6)


func _act(_delta: float) -> void:
	_bite_wait = maxi(_bite_wait - 1, 0)
	_frame += 1
	match _mode:
		Mode.SWIM:
			_swim()
		Mode.LEAP:
			_fly()
		Mode.BITE:
			_bite()


## Debaixo da água: só a barbatana e a esteira dela.
func _swim() -> void:
	if _frame == 1:
		_side = -_side
		_from = _around(_side)
		_body.visible = false
		_fin.visible = true
		_fin.position.y = -0.5
	_fin.position.y = lerpf(_fin.position.y, 0.12 if _frame < data.swim_frames - 10 else -0.9, 0.14)
	var ahead: Vector3 = _from - global_position
	ahead.y = 0.0
	var step: Vector3 = ahead * 0.075
	# Serpenteia: nadar em linha reta parece arrastado.
	step += ahead.cross(Vector3.UP).normalized() * sin(_frame * 0.22) * 0.05
	if ahead.length() > 0.25:
		global_position += step
		_fin.rotation.y = lerp_angle(_fin.rotation.y, atan2(-step.x, -step.z), 0.2)
		_fin.rotation.z = -sin(_frame * 0.22) * 0.22
	if _frame % 4 == 0:
		WaterRipples.splash(global_position, 0.55, 0.9)
	if _frame % 9 == 0:
		HeroFx.wake(get_parent(), global_position, _fin.rotation.y)
	if _frame >= data.swim_frames:
		_start_leap()


func _start_leap() -> void:
	_from = global_position
	var over: Vector3 = villain.global_position
	_to = over + (over - _from).normalized() * REACH_OUT * 0.85
	_to = _free(over, _to)
	if _to.distance_to(_from) < 2.0:
		_to = _around(-_side)
	_mode = Mode.LEAP
	_frame = 0
	_struck.clear()
	_body.visible = true
	_fin.visible = false
	var way: Vector3 = (_to - _from).normalized()
	_look(way, 1.0)
	# Um salto liso, outro em parafuso.
	_play(&"twist" if _side > 0.0 else &"leap", true)
	if _anim:
		_anim.speed_scale = 44.0 / data.leap_frames
	WaterBurst.rise(get_parent(), _from, way, 1.0)
	Sfx.once(self, &"base_splat_0", 0.0)
	_place(0.0)


## O arco: sai quase em pé, deita no alto e entra de cabeça. O corpo segue o caminho.
func _fly() -> void:
	var part: float = float(_frame) / data.leap_frames
	_place(part)
	if _loose > 0:
		_loose -= 1
		var free: float = 1.0 - float(_loose) / VAULT_FRAMES
		_body.global_transform = _held.interpolate_with(_body.global_transform, free)
	for enemy: EnemyCube in awake_near(HIT_RADIUS):
		if enemy not in _struck and part > 0.2 and part < 0.9:
			_struck.append(enemy)
			_hit(enemy, data.strike)
			leaps += int(enemy == villain)
	if _frame < data.leap_frames:
		return
	WaterBurst.plunge(get_parent(), _to, (_to - _from).normalized(), 1.0)
	Sfx.once(self, &"base_splat_1", 2.0)
	_quake(0.22)
	_mode = Mode.SWIM
	_frame = 0
	_body.visible = false
	_upright()
	if leaps >= data.leaps_to_bite and _bite_wait == 0 and villain is EnemyBoss:
		_start_bite()


func _place(part: float) -> void:
	var here: Vector3 = _from.lerp(_to, part)
	global_position = Vector3(here.x, 0.0, here.z)
	var across: float = _from.distance_to(_to)
	var high: float = (LEAP_HEIGHT + LOW) * 4.0 * part * (1.0 - part) - LOW
	# A inclinação da curva neste ponto: é para lá que a cabeça aponta.
	var climb: float = (LEAP_HEIGHT + LOW) * 4.0 * (1.0 - 2.0 * part)
	var pitch: float = atan2(climb, maxf(across, 0.5)) - PI * 0.5
	var turn: Basis = Basis(Vector3.UP, _body.rotation.y) * Basis(Vector3.RIGHT, pitch)
	_body.basis = turn
	# Gira pelo meio do corpo, não pelos pés.
	_body.position = Vector3.UP * (high + PIVOT) - turn * (Vector3.UP * PIVOT)


func _start_bite() -> void:
	leaps = 0
	_mode = Mode.BITE
	_bitten = villain as EnemyBoss
	_prey_body = _bitten.get_node("Model") as EnemyModel
	global_position = Vector3(_bitten.global_position.x, 0.0, _bitten.global_position.z)
	# De perfil para a tela e pelas costas do alvo.
	var way: Vector3 = Shop.SCREEN_RIGHT
	if (_bitten.get_node("Body") as Node3D).global_basis.z.dot(way) > 0.0:
		way = -way
	_bite_yaw = atan2(-way.x, -way.z)
	_from = global_position - way * 1.9 + Vector3.DOWN * 1.8
	_body.visible = true
	_play(&"bite")
	_hang_on()
	_bitten.pin(data.bite_frames)
	WaterBurst.rise(get_parent(), global_position - way * 1.9, way, 1.2)
	Sfx.once(self, &"base_splat_0", 0.0)


## Agarrado no pescoço, serrando de um lado para o outro.
func _bite() -> void:
	if not is_instance_valid(_bitten) or not _bitten.is_alive() or _frame >= data.bite_frames:
		_let_go()
		return
	global_position = Vector3(_bitten.global_position.x, 0.0, _bitten.global_position.z)
	_hang_on()
	if _frame < POUNCE:
		return
	if _frame == POUNCE:
		_quake(0.3)
		Sfx.once(self, &"base_splat_1", 0.0)
	if (_frame - POUNCE) % SAW_FRAMES == 0:
		var side: float = 1.0 if (_frame - POUNCE) % (SAW_FRAMES * 2) == 0 else -1.0
		_prey_body.tug(_body.global_basis.x * side)
	if _frame % 40 == 0:
		HitSpark.spawn(get_parent(), _prey_body.nape(), data.accent, 1.2)
		_quake(0.15)


## A boca não sai do lugar: a cada pose, o corpo inteiro é posto em volta dela.
func _hang_on() -> void:
	if _mode != Mode.BITE or not is_instance_valid(_prey_body):
		return
	var near: float = smoothstep(0.0, 1.0, float(_frame) / POUNCE)
	var yaw: float = _bite_yaw + BITE_SWING * sin(_frame * 0.045) * near
	_body.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, BITE_PITCH * near)
	var way: Vector3 = Basis(Vector3.UP, _bite_yaw) * Vector3.FORWARD
	var there: Vector3 = _prey_body.nape() - way * BITE_SHORT
	_body.global_position = _from.lerp(_body.global_position + there - _mouth(), near)


func _mouth() -> Vector3:
	var head: int = _skeleton.find_bone("Head")
	var local: Vector3 = _skeleton.get_bone_global_rest(head).affine_inverse() * MOUTH
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(head) * local)


## Solta, passa por cima do alvo e volta para a água do outro lado.
func _let_go() -> void:
	_bite_wait = data.bite_wait
	_mode = Mode.LEAP
	_held = _body.global_transform
	_loose = VAULT_FRAMES
	_struck.assign([_bitten] if is_instance_valid(_bitten) else [])
	var way: Vector3 = Basis(Vector3.UP, _bite_yaw) * Vector3.FORWARD
	_from = global_position - way * 1.5
	_to = _free(global_position, global_position + way * REACH_OUT * 0.85)
	_frame = roundi(VAULT * data.leap_frames)
	_look(_to - _from, 1.0)
	if _anim:
		_anim.play(&"leap", 0.12)
		_anim.seek(_frame / 60.0)
		_anim.speed_scale = 44.0 / data.leap_frames


func _rest() -> void:
	_surface()
	super()


func _scorn() -> void:
	_surface()
	super()


func _finish_visit() -> void:
	_surface()
	super()


## De pé e à vista.
func _surface() -> void:
	if not _body.visible:
		WaterBurst.rise(get_parent(), global_position, Vector3.ZERO, 0.9)
	_mode = Mode.SWIM
	_frame = 0
	_fin.visible = false
	_body.visible = true
	_upright()


func _upright() -> void:
	_body.basis = Basis(Vector3.UP, _body.rotation.y)
	_body.position = Vector3.ZERO


## Vai embora como chegou: de cabeça na água.
func _exit(part: float) -> void:
	if not _body.visible:
		return
	if part < CROUCH:
		_from = global_position
		_to = _from - _body.global_basis.z * EXIT_OUT
		return
	_play("leap")
	if _anim:
		_anim.speed_scale = 44.0 / (EXIT_FRAMES * (1.0 - CROUCH))
	_place(remap(part, CROUCH, 1.0, TAKEOFF, 1.0))
	if part >= 0.97:
		_body.visible = false
		WaterBurst.plunge(get_parent(), global_position, Vector3.ZERO, 1.2)


func _around(side: float) -> Vector3:
	var angle: float = side * 1.1 + _struck.size() + leaps * 0.9 + _frame
	var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle) * REACH_OUT
	return _free(villain.global_position, villain.global_position + out)
