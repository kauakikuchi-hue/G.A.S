class_name ModuleVault
extends Node3D
## Cofre com bomba: o 4 tem as mãos nele, mas só avança enquanto o 3 lê o diagrama. O pavio
## corre desde o primeiro toque, mais devagar com o 1 de pé. No fim dele, a sala explode.

const WORK: float = 420.0
const READ_LEFT: float = 100000.0
const FUSE: float = 1500.0
## Com o 1 marcando o tempo, o pavio corre a esta parte da velocidade.
const TIMED: float = 0.65
const BLAST: float = 4.2
const REWARD: int = 90
const BOMB: AttackData = preload("res://data/attack_grenade.tres")
const FUSE_COLOR: Color = Color(1.0, 0.25, 0.12, 0.8)

var _director: BunkerDirector
var _hands: Station
var _diagram: Station
var _fuse: float = FUSE
var _light: StandardMaterial3D = GasFx.material(FUSE_COLOR)
var _bar: MeshInstance3D = MeshInstance3D.new()
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(director: BunkerDirector) -> void:
	_director = director


func _ready() -> void:
	_block(Vector3(1.5, 1.6, 1.1), Vector3(0.0, 0.8, 0.0), Color(0.24, 0.26, 0.3))
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.5, 1.6, 1.1)
	shape.shape = box
	shape.position.y = 0.8
	body.add_child(shape)
	add_child(body)
	_block(Vector3(0.7, 0.7, 0.1), Vector3(0.0, 0.9, 0.58), Color(0.5, 0.52, 0.56))
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.5, 0.14, 0.14)
	_bar.mesh = mesh
	_bar.material_override = _light
	_bar.position.y = 1.85
	add_child(_bar)
	# O 4 trabalha na frente do cofre; o diagrama fica do outro lado da sala.
	_hands = _add_station(4, WORK, Vector3(0.0, 0.0, 1.9))
	_diagram = _add_station(3, READ_LEFT, Shop.SCREEN_RIGHT * 3.4)
	_hands.done.connect(_open)
	_block_way(true)
	_sfx.stream = SfxSynth.make_click()
	_sfx.volume_db = -12.0
	add_child(_sfx)


func _exit_tree() -> void:
	_block_way(false)


func _physics_process(_delta: float) -> void:
	_hands.enabled = is_read()
	if _hands.progress() > 0.0 or _fuse < FUSE:
		_fuse -= TIMED if _stands(Squad.LEADER) else 1.0
	var left: float = fuse_left()
	_bar.scale.x = maxf(left, 0.01)
	_light.albedo_color.a = 0.8 if left > 0.35 or int(_fuse / 8.0) % 2 == 0 else 0.25
	if _fuse < FUSE and int(_fuse) % 60 == 0 and not _sfx.playing:
		_sfx.play()
	if _fuse <= 0.0:
		_explode()


## De 1 a 0.
func fuse_left() -> float:
	return clampf(_fuse / FUSE, 0.0, 1.0)


## O 3 está no diagrama; com ele no chão, o 4 vai na sorte.
func is_read() -> bool:
	if not _stands(3):
		return true
	for agent: AgentCube in _director.squad.standing():
		var to: Vector3 = agent.global_position - _diagram.global_position
		if agent.number() == 3 and Vector2(to.x, to.z).length() <= Station.RADIUS:
			return true
	return false


## A IA dá a volta no cofre.
func _block_way(solid: bool) -> void:
	var tile: Vector2i = PathGrid.tile_of(global_position)
	for x: int in range(-1, 2):
		_director.map.grid.set_solid(tile + Vector2i(x, 0), solid)


func _stands(number: int) -> bool:
	return _director.squad.standing().any(
		func(agent: AgentCube) -> bool: return agent.number() == number
	)


func _open() -> void:
	Coin.drop(_director, global_position, REWARD, _director.squad.player)
	GasFx.ring(_director, global_position, 3.0, ShopStand.TECH)
	queue_free()


func _explode() -> void:
	GasFx.ring(_director, global_position, BLAST, FUSE_COLOR)
	for agent: AgentCube in _director.squad.standing():
		var to: Vector3 = agent.global_position - global_position
		to.y = 0.0
		if to.length() <= BLAST:
			var chest: Vector3 = agent.global_position + Vector3.UP * 0.6
			agent.damageable.take_hit(BOMB, to.normalized(), chest)
	queue_free()


func _add_station(number: int, frames: float, away: Vector3) -> Station:
	var station: Station = Station.new().setup(_director.squad, number, frames)
	station.call_distance = Station.ROOM_DISTANCE
	add_child(station)
	station.global_position = _director.map.grid.free_spot(global_position, global_position + away)
	return station


func _block(size: Vector3, at: Vector3, tint: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
