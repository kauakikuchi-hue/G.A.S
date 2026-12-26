class_name Hero
extends Node3D
## Herói licenciado: a IA o controla do começo ao fim. Nada o fere; ele é a estrela. Luta em
## qualquer sala contra quem estiver acordado, o chefe primeiro. Sem ameaça que valha o tempo dele,
## reclama e vai embora.

## Veio à toa.
signal scorned
## Saiu de cena.
signal left_us

const DROP_FRAMES: int = 26
const DROP_HEIGHT: float = 13.0
const LAND_FRAMES: int = 40
const EXIT_FRAMES: int = 46
const LOOPS: Array[StringName] = [
	&"idle", &"run", &"haul", &"bite", &"carry", &"cheer", &"sulk", &"fall", &"dash"
]
## Segundos para um movimento virar o outro. Golpe e pouso entram secos; pose assenta.
const BLENDS: Dictionary[StringName, float] = {
	&"land": 0.03,
	&"rise": 0.0,
	&"leap": 0.0,
	&"twist": 0.0,
	&"jab": 0.03,
	&"hook": 0.03,
	&"kick": 0.03,
	&"upper": 0.03,
	&"dash": 0.05,
	&"run": 0.09,
	&"haul": 0.09,
	&"launch": 0.08,
}
const BLEND: float = 0.2
## Quanto o corpo deita na curva e na arrancada, em radianos, e a mola disso.
const LEAN: Vector2 = Vector2(0.035, 0.12)
const MAX_LEAN: float = 0.5
const LEAN_PULL: float = 130.0
const LEAN_BRAKE: float = 13.0
## Acima disto num quadro ele sumiu e reapareceu: não é velocidade.
const BLINK: float = 0.9
## De costas para a tela o gesto some: o mais virado que ele se apresenta é meio perfil.
const TO_CROWD: float = 0.7
## Ponto da saída em que os pés largam o chão.
const LIFT_OFF: float = 0.3
## Acima disto as pernas viram um borrão feio.
const MAX_PACE: float = 2.6
const REACH: float = 16.0

var data: HeroData
var director: BunkerDirector
var squad: Squad
## Em quem ele está de olho: o chefe de pé ou o mutante acordado mais perto.
var villain: EnemyCube

var _drop_left: int = DROP_FRAMES
var _land_left: int = 0
var _wait: int = 20
var _done: bool = false
## Havia ameaça quando ele veio. Se ela cai antes do pouso, não foi à toa.
var _was_needed: bool = false
## Quadros até ir embora; -1 enquanto há trabalho.
var _stay: int = -1
var _exit_left: int = -1
var _rules: RadioData = RadioData.load_data()
var _body: Node3D = Node3D.new()
var _anim: AnimationPlayer
var _model: Node3D
## Para onde ele se vira quando é a vez dele de aparecer.
var _stage: Vector3 = Shop.SCREEN_DOWN
var _spot: Vector3 = Vector3.INF
var _pace: Vector3 = Vector3.ZERO
var _lean: Vector2 = Vector2.ZERO
var _lean_speed: Vector2 = Vector2.ZERO
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(new_director: BunkerDirector, new_data: HeroData) -> void:
	director = new_director
	data = new_data
	squad = director.squad
	villain = _pick_prey()
	_was_needed = director.has_big_threat()


func _ready() -> void:
	add_to_group(WaterRipples.WADERS)
	add_child(_body)
	_dress()
	Sfx.dress(_sfx, &"swing")
	_sfx.unit_size = 12.0
	add_child(_sfx)
	_body.position.y = DROP_HEIGHT
	_take_stage(_to_team())
	_look(_stage, 1.0)
	_play("fall")


## A missão acabou: resta a pose.
func celebrate() -> void:
	_done = true
	_stay = -1
	_take_stage(_to_team())
	_play("cheer")


## Perdeu a glória: vira a cara para a equipe e fica de mal.
func sulk() -> void:
	celebrate()
	_take_stage(-_to_team())
	_play("sulk")


func has_landed() -> bool:
	return _drop_left <= 0


## Reclamando ou se despedindo: já não luta.
func is_leaving() -> bool:
	return _stay >= 0 or _exit_left >= 0


func _physics_process(delta: float) -> void:
	_perform(delta)
	_bend(delta)


func _perform(delta: float) -> void:
	if _drop_left > 0:
		_drop_left -= 1
		# Cai cada vez mais rápido.
		var fallen: float = 1.0 - float(_drop_left) / DROP_FRAMES
		_body.position.y = DROP_HEIGHT * (1.0 - fallen * (0.45 + 0.55 * fallen))
		if _drop_left == 0:
			_land()
		return
	if _exit_left >= 0:
		_exit_left -= 1
		_exit(1.0 - float(_exit_left) / EXIT_FRAMES)
		if _exit_left < 0:
			left_us.emit()
			queue_free()
		return
	if _done or _stay >= 0:
		_body.position.y = move_toward(_body.position.y, 0.0, delta * 12.0)
		_look(_stage, 0.18)
		if not _done:
			_say_goodbye()
	elif _land_left > 0:
		_land_left -= 1
	else:
		_fight(delta)


func _say_goodbye() -> void:
	_stay -= 1
	if _stay < 0:
		_exit_left = EXIT_FRAMES
		_play("launch")


func _fight(delta: float) -> void:
	if not _is_busy():
		villain = _pick_prey()
		if not director.has_big_threat():
			_finish_visit()
			return
	if not is_instance_valid(villain) or not villain.is_alive():
		villain = _pick_prey()
	if villain == null:
		_rest()
		return
	_wait = maxi(_wait - 1, 0)
	_act(delta)


## O que cada herói faz por quadro, com um alvo de pé.
func _act(_delta: float) -> void:
	pass


## O chefe caiu, mas pode levantar: espera de guarda.
func _rest() -> void:
	_body.position.y = move_toward(_body.position.y, 0.0, 0.2)
	_play("idle")


## No meio de um golpe que não dá para largar.
func _is_busy() -> bool:
	return false


## A saída, de 0 a 1. Por padrão ele agacha, empurra o chão e dispara para o alto.
func _exit(part: float) -> void:
	if part <= LIFT_OFF:
		return
	if _body.position.y <= 0.0:
		_quake(0.4)
		HeroFx.dust(get_parent(), global_position, 1.3, 7)
		WaterRipples.splash(global_position, 1.0, 1.0)
	var risen: float = (part - LIFT_OFF) / (1.0 - LIFT_OFF)
	_body.position.y = DROP_HEIGHT * 1.3 * risen * (0.3 + 0.7 * risen)


func _finish_visit() -> void:
	_stay = _rules.cheer_frames
	_take_stage(_to_team())
	_play("cheer")


## Chegou e não havia ameaça que valesse o tempo dele.
func _scorn() -> void:
	_stay = _rules.scorn_frames
	_take_stage(_to_team())
	_play("scorn")
	director.announced.emit("%s: PERDA DE TEMPO" % data.display_name.to_upper())
	Sfx.once(self, &"code_bad", -6.0)
	scorned.emit()


## Zero quando só o corpo está à mostra, sem equipe.
func _to_team() -> Vector3:
	return squad.player.global_position - global_position if squad else Vector3.ZERO


## Escolhe para onde se apresentar: para `way`, sem dar as costas para a tela.
func _take_stage(way: Vector3) -> void:
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Shop.SCREEN_DOWN
	if way.dot(Shop.SCREEN_DOWN) < TO_CROWD:
		var side: float = -1.0 if way.dot(Shop.SCREEN_RIGHT) < 0.0 else 1.0
		var aside: Vector3 = Shop.SCREEN_RIGHT * side * sqrt(1.0 - TO_CROWD * TO_CROWD)
		way = Shop.SCREEN_DOWN * TO_CROWD + aside
	_stage = way


func _land() -> void:
	_quake(0.7)
	HeroFx.dust(get_parent(), global_position, 1.8, 10)
	WaterRipples.splash(global_position, 1.2, 1.0)
	if _done:
		return
	if director.has_big_threat():
		_land_left = LAND_FRAMES
		_play("land")
	elif _was_needed:
		_finish_visit()
	else:
		_scorn()


func _quake(trauma: float) -> void:
	var camera: IsoCamera = get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.add_trauma(trauma)


## O chefe de pé vem antes de todos; senão, o acordado mais perto.
func _pick_prey() -> EnemyCube:
	if director.has_big_threat() and director.boss.is_alive():
		return director.boss
	var near: Array[EnemyCube] = awake_near(REACH)
	return near[0] if near else null


## Mutantes acordados e de pé à volta, do mais perto ao mais longe.
func awake_near(reach: float) -> Array[EnemyCube]:
	var found: Array[EnemyCube] = []
	var here: Vector3 = global_position if is_inside_tree() else squad.player.global_position
	for node: Node in squad.get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or enemy.asleep or not enemy.is_alive() or not enemy.can_process():
			continue
		if enemy.global_position.distance_to(here) <= reach:
			found.append(enemy)
	found.sort_custom(
		func(a: EnemyCube, b: EnemyCube) -> bool:
			return (
				a.global_position.distance_squared_to(here)
				< b.global_position.distance_squared_to(here)
			)
	)
	return found


func _hit_villain(attack: AttackData) -> void:
	_hit(villain, attack)


func _hit(enemy: EnemyCube, attack: AttackData) -> void:
	if not is_instance_valid(enemy) or not enemy.life.can_be_hit():
		return
	var dir: Vector3 = enemy.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var at: Vector3 = enemy.global_position + Vector3.UP * enemy.stats.body_size.y * 0.6
	enemy.life.take_hit(attack, dir, at)
	HitSpark.spawn(get_parent(), at, data.accent, 1.8)
	_quake(attack.shake_trauma)
	_sfx.play()


## Quem corre deita para dentro da curva, vai de peito na arrancada e senta na freada.
func _bend(delta: float) -> void:
	if _model == null:
		return
	var pace: Vector3 = Vector3.ZERO
	if _spot != Vector3.INF and _spot.distance_to(global_position) < BLINK:
		pace = (global_position - _spot) / delta
	_spot = global_position
	var push: Vector3 = (pace - _pace) * _body.global_basis.orthonormalized()
	_pace = _pace.lerp(pace, 0.25)
	var goal: Vector2 = Vector2.ZERO
	# No ar, quem inclina é o salto.
	if absf(_body.position.y) < 0.05:
		goal = Vector2(push.z * LEAN.x, -push.x * LEAN.y).limit_length(MAX_LEAN)
	_lean_speed += ((goal - _lean) * LEAN_PULL - _lean_speed * LEAN_BRAKE) * delta
	_lean += _lean_speed * delta
	_model.basis = (
		Basis.from_euler(Vector3(_lean.x, 0.0, _lean.y))
		* Basis(Vector3.UP, PI).scaled(Vector3.ONE * data.model_scale)
	)


## Corre pelo chão, contornando paredes. Verdadeiro quando chegou. `step` é a velocidade em que os
## pés da animação `gait` andam.
func _run_to(
	spot: Vector3,
	speed: float,
	near: float,
	delta: float,
	gait: StringName = &"run",
	step: float = data.model_step
) -> bool:
	var to: Vector3 = spot - global_position
	to.y = 0.0
	if to.length() <= near:
		return true
	var move: Vector3 = to.normalized() * minf(speed * delta, to.length())
	global_position += move
	_look(move)
	_play(gait)
	if _anim:
		_anim.speed_scale = minf(speed / (step * data.model_scale), MAX_PACE)
	return false


func _look(dir: Vector3, weight: float = 0.35) -> void:
	if Vector2(dir.x, dir.z).length() > 0.0001:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-dir.x, -dir.z), weight)


func _play(anim: StringName, restart: bool = false) -> void:
	if _anim == null or not _anim.has_animation(anim):
		return
	if _anim.current_animation == anim:
		if restart:
			_anim.seek(0.0, true)
		return
	_anim.speed_scale = 1.0
	# Sem `stop()` antes: ele apaga a pose atual e a troca vira um tranco.
	_anim.play(anim, BLENDS.get(anim, BLEND))


func _free(from: Vector3, spot: Vector3) -> Vector3:
	spot.y = 0.0
	if PathGrid.current == null:
		return spot
	return PathGrid.current.free_spot(Vector3(from.x, 0.0, from.z), spot)


func _dress() -> void:
	if data.model == null:
		return
	var model: Node3D = data.model.instantiate()
	model.scale = Vector3.ONE * data.model_scale
	model.rotation.y = PI
	_body.add_child(model)
	_model = model
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
		BodySkin.wear(mesh as MeshInstance3D)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for loop: StringName in LOOPS:
		if _anim.has_animation(loop):
			_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
