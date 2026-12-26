class_name HeroQuickstep
extends Hero
## Rápido demais para ser visto. Chega e o mundo inteiro desacelera menos ele: some, reaparece
## batendo em até cinco mutantes e só o rastro mostra por onde passou, com as cópias do corpo e os
## raios. Fora disso, tira os reféns da sala e puxa quem está a um triz de apanhar, com o mundo
## parado em preto e branco.

enum Mode { FREE, BLITZ }

const CARRY_HEIGHT: float = 1.1
const PULL: float = 6.5
const PASS_BY: float = 1.7
const BLOWS: Array[StringName] = [&"jab", &"hook", &"kick", &"upper"]
## Quadro do golpe em que o punho chega.
const CONTACT: int = 3
## A freada depois da rajada: quanto dura e quanto ele escorrega por quadro no começo.
const SKID_FRAMES: int = 28
const SKID_STEP: float = 0.2
const GHOST_SECONDS: float = 0.42
const CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)
## Cópias entre um mutante e o outro.
const COPIES: int = 3

var saves: int = 0

var _mode: Mode = Mode.FREE
var _save_wait: int = 0
var _slow_wait: int = 0
var _carrying: Civilian
var _trail: int = 0
var _marks: Array[EnemyCube] = []
var _blow: int = 0
var _blow_wait: int = 0
var _prey: EnemyCube
var _skid: int = 0
var _ghosts: HeroGhosts


func _ready() -> void:
	super()
	_ghosts = HeroGhosts.new().setup(data)
	add_child(_ghosts)


func _exit_tree() -> void:
	SlowTime.stop()


func celebrate() -> void:
	super()
	_mode = Mode.FREE
	SlowTime.stop()


func _is_busy() -> bool:
	return _mode == Mode.BLITZ


func _act(delta: float) -> void:
	_save_wait = maxi(_save_wait - 1, 0)
	_slow_wait = maxi(_slow_wait - 1, 0)
	_trail += 1
	if _mode == Mode.BLITZ:
		_blitz()
		return
	if _save_wait == 0 and _save_someone():
		return
	if _skid > 0:
		_brake()
		return
	if _wait == 0:
		_drop_civilian()
		_start_blitz()
		return
	if _carry_civilian(delta):
		return
	_circle(delta)


## Escolhe os alvos. Quando pode, para o mundo; senão, passa por dois e volta a correr.
func _start_blitz() -> void:
	var slows: bool = _slow_wait == 0
	var count: int = data.blitz_targets if slows else 2
	_marks = awake_near(REACH).slice(0, count)
	if _marks.is_empty():
		_marks = [villain]
	# Sobrou golpe: vai para o chefe, ou para o primeiro da fila.
	while _marks.size() < count:
		_marks.append(villain)
	_mode = Mode.BLITZ
	_blow = 0
	_blow_wait = 8
	_play("dash")
	if slows:
		_slow_wait = data.slow_wait
		SlowTime.begin(data.slow_frames)
		SlowVeil.play(self, data.slow_frames)
		Sfx.once(self, &"hero_wake", -4.0)


## Um golpe a cada poucos quadros, cada um num lugar da sala.
func _blitz() -> void:
	_blow_wait -= 1
	if _blow > 0 and _blow_wait == data.blitz_gap - CONTACT:
		_hit(_prey, data.strike)
	if _blow_wait > 0:
		return
	if _blow >= _marks.size():
		_mode = Mode.FREE
		_wait = data.strike_wait
		_skid = SKID_FRAMES
		_play("land", true)
		return
	var prey: EnemyCube = _marks[_blow]
	_blow += 1
	if not is_instance_valid(prey) or not prey.is_alive():
		_prey = null
		return
	_prey = prey
	_blow_wait = data.blitz_gap
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _blow * 2.4 + _trail)
	var spot: Vector3 = _free(prey.global_position, prey.global_position + side * PASS_BY)
	_blur_to(spot, &"dash")
	_look(prey.global_position - spot, 1.0)
	_play(BLOWS[_blow % BLOWS.size()], true)


## Escorrega de lado até parar, levantando poeira.
func _brake() -> void:
	var left: float = float(_skid) / SKID_FRAMES
	_skid -= 1
	var slide: Vector3 = -_body.global_basis.z * SKID_STEP * left * left
	global_position = _free(global_position, global_position + slide)
	if _skid % 5 == 0 and left > 0.4:
		HeroFx.dust(get_parent(), global_position + slide * 3.0, 0.5, 3)


## Muda de lugar num quadro só. O que fica no caminho é o rastro.
func _blur_to(spot: Vector3, pose: StringName) -> void:
	var from: Vector3 = global_position
	var way: Vector3 = spot - from
	way.y = 0.0
	if way.length() > 0.2:
		_look(way, 1.0)
	var copies: int = mini(COPIES, ceili(way.length() / 1.1))
	for i: int in copies:
		var part: float = float(i) / copies
		var at: Transform3D = (
			_body.global_transform
			* Transform3D(
				Basis(Vector3.UP, PI).scaled(Vector3.ONE * data.model_scale), Vector3.ZERO
			)
		)
		at.origin = from + way * part
		_ghosts.stamp(at, pose, 0.03 * i, GHOST_SECONDS * (0.55 + 0.6 * part))
	var colors: Array[Color] = [Color(0.92, 1.0, 0.8), data.color, data.accent]
	HeroFx.lightning(get_parent(), from + CHEST, spot + CHEST, colors)
	if way.length() > 2.0:
		HeroFx.dust(get_parent(), from, 0.55, 3)
	WaterRipples.splash(from, 0.7, 1.2)
	global_position = Vector3(spot.x, 0.0, spot.z)


## Entre um ataque e outro, corre em volta do alvo sem parar.
func _circle(delta: float) -> void:
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _trail * 0.05) * 4.2
	var goal: Vector3 = _free(villain.global_position, villain.global_position + side)
	if global_position.distance_to(goal) > REACH * 0.5:
		_blur_to(goal, &"dash")
		return
	_run_to(goal, data.speed, 0.2, delta)
	_streak()


## O agente mais perto de apanhar; quem o jogador controla vem antes.
func _save_someone() -> bool:
	var team: Array[AgentCube] = squad.standing()
	team.erase(squad.player)
	if not squad.player.is_down():
		team.push_front(squad.player)
	for agent: AgentCube in team:
		if agent.is_dodging():
			continue
		var threat: EnemyCube = _threat_to(agent)
		if threat == null:
			continue
		_pull_out(agent, threat)
		return true
	return false


func _threat_to(agent: AgentCube) -> EnemyCube:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or not enemy.is_alive():
			continue
		var left: int = enemy.frames_to_hit(agent.damageable)
		if left >= 1 and left <= data.save_margin:
			return enemy
	return null


func _pull_out(agent: AgentCube, threat: EnemyCube) -> void:
	_save_wait = data.save_wait
	saves += 1
	var from: Vector3 = agent.global_position
	var spot: Vector3 = _free(from, from + threat.way_out(from) * PULL)
	if spot.distance_to(from) < PULL * 0.5:
		spot = _free(from, from - threat.way_out(from) * PULL)
	_drop_civilian()
	_blur_to(from, &"dash")
	RescueFlash.play(self)
	_blur_to(spot, &"carry")
	# Larga o agente e ainda escorrega até parar.
	_skid = SKID_FRAMES
	_play("land", true)
	agent.velocity = Vector3.ZERO
	agent.global_position = Vector3(spot.x, from.y, spot.z)
	global_position = Vector3(spot.x, 0.0, spot.z) + Vector3.RIGHT * 0.8


## Verdadeiro enquanto há refém para levar.
func _carry_civilian(delta: float) -> bool:
	if not is_instance_valid(director.fight):
		return false
	if _carrying:
		var out: Vector3 = director.fight.way_out()
		if _run_to(out, data.carry_speed, 0.8, delta, &"haul", data.haul_step):
			_carrying.rescue()
			_carrying = null
		else:
			_carrying.global_position = global_position + Vector3.UP * CARRY_HEIGHT
			_streak()
		return true
	var next: Civilian = director.fight.nearest_civilian(global_position)
	if next == null:
		return false
	_streak()
	if _run_to(next.global_position, data.carry_speed, 0.7, delta):
		_carrying = next
		next.pick_up()
	return true


func _drop_civilian() -> void:
	if _carrying:
		_carrying.put_down(global_position)
		_carrying = null


## Correndo, também deixa cópias e um fio de raio.
func _streak() -> void:
	if _trail % 6 != 0:
		return
	var at: Transform3D = (
		_body.global_transform
		* Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * data.model_scale), Vector3.ZERO)
	)
	_ghosts.stamp(at, &"haul" if _carrying else &"dash", 0.03, 0.26)
	if _trail % 12 == 0:
		var back: Vector3 = _body.global_basis.z * 1.8
		var ends: Array[Color] = [data.color]
		HeroFx.lightning(
			get_parent(), global_position + CHEST, global_position + CHEST + back, ends
		)


## Sai como chegou: um borrão até a beirada da tela.
func _exit(part: float) -> void:
	if part > 0.4 and _body.visible:
		_blur_to(global_position - _body.global_basis.z * 14.0, &"dash")
		_body.visible = false
