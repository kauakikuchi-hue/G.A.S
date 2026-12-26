class_name WashroomGag
extends Node3D
## As graças do banheiro. Dar a descarga leva a água fria embora: o cano treme até o chuveiro e
## quem está no banho pula. Bater na cabine ocupada tem resposta. Só na tela: nada muda no jogo.

signal answered

## Segundos entre a descarga e o chuveiro ferver, e quanto a fervura dura.
const TRAVEL: float = 1.1
const SCALD: float = 2.6
## As cinco batidas, em segundos, e as duas de volta.
const KNOCKS: Array[float] = [0.0, 0.32, 0.48, 0.64, 0.96]
const REPLY: Array[float] = [1.6, 1.92]
const STEAM: Color = Color(0.84, 0.87, 0.89, 0.5)
const WATER: Color = Color(0.72, 0.8, 0.86, 0.5)
## O crivo, visto do pé do chuveiro.
const HEAD: Vector3 = Vector3(0.0, 1.78, 0.34)

@export var pipes: Array[Node3D] = []
@export var bather: Patron
@export var shower: Node3D
@export var busy_door: Node3D
@export var sitter: Patron
@export var flush: InteractSpot
@export var knock: InteractSpot

var _scalding: bool = false
var _flushing: Tween
var _knocking: Tween
var _water: CPUParticles3D
var _steam: CPUParticles3D


func _ready() -> void:
	flush.used.connect(_flush.unbind(1))
	knock.used.connect(_knock.unbind(1))
	bather.rest.call_deferred("lean")
	_water = _spray(_streak(), 46, 0.38)
	_water.position = HEAD
	_water.direction = Vector3.DOWN
	_water.spread = 7.0
	_water.initial_velocity_min = 2.6
	_water.initial_velocity_max = 3.0
	_steam = _spray(null, 22, 1.5)
	Puff.dress(_steam, 0.5, STEAM)
	_steam.position = HEAD + Vector3.DOWN * 1.2
	_steam.direction = Vector3.UP
	_steam.spread = 40.0
	_steam.initial_velocity_min = 0.5
	_steam.initial_velocity_max = 1.1
	_steam.gravity = Vector3.ZERO
	_steam.emitting = false
	add_child(_running())


func is_scalding() -> bool:
	return _scalding


func _flush() -> void:
	if _flushing and _flushing.is_running():
		return
	Sfx.once(self, &"base_flush", -9.0)
	_flushing = create_tween()
	var step: float = TRAVEL / maxi(pipes.size(), 1)
	for pipe: Node3D in pipes:
		_flushing.tween_callback(_rattle.bind(pipe))
		_flushing.tween_interval(step)
	_flushing.tween_callback(_scald.bind(true))
	_flushing.tween_interval(SCALD)
	_flushing.tween_callback(_scald.bind(false))


func _rattle(pipe: Node3D) -> void:
	Sfx.once(self, &"base_pipe", -14.0)
	var home: Vector3 = pipe.position
	var shake: Tween = create_tween()
	for i: int in 6:
		var way: float = 0.03 if i % 2 == 0 else -0.03
		shake.tween_property(pipe, "position", home + Vector3(0.0, way, 0.0), 0.04)
	shake.tween_property(pipe, "position", home, 0.05)


## A água vira vapor e quem está embaixo pula para trás.
func _scald(on: bool) -> void:
	_scalding = on
	_water.emitting = not on
	_steam.emitting = on
	if not on:
		return
	Sfx.once(self, &"base_steam", -10.0)
	bather.cheer(SCALD)
	var home: Vector3 = bather.position
	var hop: Tween = create_tween()
	hop.tween_property(bather, "position", home + Vector3(0.45, 0.35, 0.0), 0.16)
	hop.tween_property(bather, "position", home + Vector3(0.62, 0.0, 0.0), 0.14)
	hop.tween_interval(SCALD - 0.7)
	hop.tween_property(bather, "position", home, 0.4)


func _knock() -> void:
	if _knocking and _knocking.is_running():
		return
	_knocking = create_tween()
	var last: float = 0.0
	for at: float in KNOCKS + REPLY:
		_knocking.tween_interval(at - last)
		_knocking.tween_callback(_beat.bind(at in REPLY))
		last = at
	_knocking.tween_callback(func() -> void: answered.emit())


func _beat(from_inside: bool) -> void:
	Sfx.once(self, &"base_knock", -13.0 if from_inside else -8.0)
	var push: Tween = create_tween()
	push.tween_property(busy_door, "rotation:y", -0.05 if from_inside else 0.05, 0.03)
	push.tween_property(busy_door, "rotation:y", 0.0, 0.09)


## A água correndo, que só se ouve de perto.
func _running() -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	Sfx.dress(player, &"base_shower", -16.0)
	(player.stream as AudioStreamOggVorbis).loop = true
	player.unit_size = 1.6
	player.max_distance = 9.0
	player.position = to_local(shower.to_global(HEAD))
	player.autoplay = true
	return player


static func _streak() -> Mesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.012, 0.18, 0.012)
	mesh.material = GasFx.material(WATER)
	return mesh


func _spray(mesh: Mesh, amount: int, life: float) -> CPUParticles3D:
	var drops: CPUParticles3D = CPUParticles3D.new()
	drops.mesh = mesh
	drops.amount = amount
	drops.lifetime = life
	shower.add_child(drops)
	return drops
