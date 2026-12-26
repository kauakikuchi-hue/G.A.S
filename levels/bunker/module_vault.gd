class_name ModuleVault
extends TeamModule
## Cofre com bomba: o 4 tem as mãos nele, mas só avança enquanto o 3 lê o diagrama. O pavio
## corre desde a primeira volta do segredo, mais devagar com o 1 de pé. No fim dele, a sala explode.

const VAULT: WorkKind = preload("res://data/work/cofre.tres")
const DIAGRAM: WorkKind = preload("res://data/work/diagrama.tres")
const FUSE: float = 1500.0
## Com o 1 marcando o tempo, o pavio corre a esta parte da velocidade.
const TIMED: float = 0.65
const BLAST: float = 4.2
const REWARD: int = 90
const BOMB: AttackData = preload("res://data/attack_grenade.tres")
const FUSE_COLOR: Color = Color(1.0, 0.25, 0.12, 0.8)
## O relógio da bomba, em cima do cofre.
const CLOCK_AT: Vector3 = Vector3(-0.2, 1.74, 0.0)
const CLOCK_WIDE: float = 0.9
## Os dois lugares de trabalho ficam a pelo menos esta distância.
const APART: float = 3.0

var _hands: Station
var _diagram: Station
var _fuse: float = FUSE
var _clock: LampStrip = LampStrip.make(CLOCK_WIDE, FUSE_COLOR)
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	_hands = _add_station(VAULT)
	_hands.paused = true
	_hands.done.connect(_open)
	_hands.prop.add_child(_clock)
	_clock.position = CLOCK_AT
	_clock.rotation.x = -deg_to_rad(20.0)
	_hands.raise_plate()
	global_position = _hands.place.middle()
	# O 4 trabalha na frente do cofre; o diagrama fica do outro lado da sala.
	var near: Array[Vector2i] = PathGrid.tiles_around(_hands.spot.global_position, APART)
	_diagram = _add_station(DIAGRAM, Shop.SCREEN_RIGHT * 3.4, near)
	Sfx.dress(_sfx, &"click", -10.0)
	add_child(_sfx)


## A bomba não fica na sala depois de aberta ou de explodir.
func _exit_tree() -> void:
	super()
	if is_instance_valid(_clock):
		_clock.queue_free()


func _physics_process(_delta: float) -> void:
	_hands.paused = not is_read()
	var burning: bool = _hands.progress() > 0.0 or _fuse < FUSE
	if burning:
		_fuse -= TIMED if _stands(Squad.LEADER) else 1.0
	# Cinco luzes que vão se apagando; a última acesa pisca.
	_clock.show_count(ceili(fuse_left() * LampStrip.COUNT) - int(burning), burning)
	if _fuse < FUSE and int(_fuse) % 60 == 0 and not _sfx.playing:
		_sfx.play()
	if _fuse <= 0.0:
		_explode()


## De 1 a 0.
func fuse_left() -> float:
	return clampf(_fuse / FUSE, 0.0, 1.0)


## O 3 está no diagrama; com ele no chão, o 4 vai na sorte.
func is_read() -> bool:
	return _diagram.is_busy() or not _stands(3)


func _stands(number: int) -> bool:
	return director.squad.standing().any(
		func(agent: AgentCube) -> bool: return agent.number() == number
	)


func _open() -> void:
	Coin.drop(director, _hands.spot.global_position, REWARD, director.squad.player)
	GasFx.ring(director, global_position, 3.0, GasFx.TECH)
	queue_free()


func _explode() -> void:
	GasFx.ring(director, global_position, BLAST, FUSE_COLOR)
	for agent: AgentCube in director.squad.standing():
		var to: Vector3 = agent.global_position - global_position
		to.y = 0.0
		if to.length() <= BLAST:
			var chest: Vector3 = agent.global_position + Vector3.UP * 0.6
			agent.damageable.take_hit(BOMB, to.normalized(), chest)
	queue_free()
