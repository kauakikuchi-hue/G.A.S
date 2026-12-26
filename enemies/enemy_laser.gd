class_name EnemyLaser
extends Node3D
## O desenho do tiro do Atirador: carga nos olhos, fio de mira, trava, feixe, impacto e o rastro
## que se rasga. Nenhuma regra mora aqui: recebe de onde sai e onde bate.

const BEAM: Shader = preload("res://enemies/fx/laser.gdshader")
const FLOOR: Shader = preload("res://enemies/fx/laser_floor.gdshader")
const CHARGE: Shader = preload("res://enemies/fx/laser_charge.gdshader")
const TICK: float = 1.0 / 60.0
const FLOOR_HEIGHT: float = 0.02
const FLOOR_WIDTH: float = 1.5
const GLOW_SIZE: float = 1.3
const DOT_SIZE: float = 0.4
const AIM_LIGHT: float = 0.1
const SHOT_LIGHT: float = 0.6
## Quadros em que o feixe se rasga depois do tiro.
const FADE_FRAMES: int = 15

static var _floor_look: ShaderMaterial

var beam: MeshInstance3D
var color: Color = Color(1.0, 0.16, 0.1)

var _light: MeshInstance3D
var _glow: MeshInstance3D
var _dot: MeshInstance3D
var _age: int = 0


func _ready() -> void:
	top_level = true
	beam = FxArt.stroke(BEAM, color)
	# A folha é aberta no shader: sem folga, a câmera a daria por fora da tela.
	beam.extra_cull_margin = 2.0
	if _floor_look == null:
		_floor_look = ShaderMaterial.new()
		_floor_look.shader = FLOOR
	_light = FxArt.strip(_floor_look)
	FxArt.paint(_light, color)
	_glow = FxArt.card(CHARGE, color)
	_dot = FxArt.card(FxArt.GLINT, color)
	for part: MeshInstance3D in [_light, beam, _glow, _dot]:
		add_child(part)
	stop()


## `share` de 0 a 1 na preparação; `lock` de 0 a 1 depois que travou, ou negativo se ainda segue.
func aim(from: Vector3, to: Vector3, share: float, lock: float) -> void:
	_age += 1
	var held: bool = lock >= 0.0
	beam.set_instance_shader_parameter(&"fired", 0.0)
	beam.set_instance_shader_parameter(&"locked", 1.0 if held else 0.0)
	beam.set_instance_shader_parameter(&"closing", smoothstep(0.0, 0.8, lock))
	FxArt.erode(beam, 0.0)
	_glow.visible = true
	_glow.global_position = from
	_glow.scale = Vector3.ONE * GLOW_SIZE * lerpf(0.7, 1.0, share)
	FxArt.erode(_glow, 0.0)
	_glow.set_instance_shader_parameter(&"charge", share)
	_glow.set_instance_shader_parameter(&"age", _age * TICK)
	# Travado, pisca: a hora de sair da linha.
	var blink: bool = held and _age % 6 < 3
	_stretch(from, to, AIM_LIGHT * (3.0 if blink else 1.0))
	_dot.visible = beam.visible
	_dot.global_position = to
	_dot.scale = Vector3.ONE * DOT_SIZE * (1.5 if blink else 1.0)


func fire(from: Vector3, to: Vector3) -> void:
	beam.set_instance_shader_parameter(&"fired", 1.0)
	FxArt.erode(beam, 0.0)
	FxArt.vary(beam)
	_stretch(from, to, SHOT_LIGHT)
	_glow.set_instance_shader_parameter(&"charge", 1.0)
	_glow.scale = Vector3.ONE * GLOW_SIZE * 1.3
	_dot.visible = beam.visible
	_dot.global_position = to
	_dot.scale = Vector3.ONE * DOT_SIZE * 3.6


## `since` quadros depois do tiro: o feixe se rasga onde foi disparado.
func fade(since: int) -> void:
	_age += 1
	var gone: float = float(since) / FADE_FRAMES
	if gone >= 1.0:
		stop()
		return
	beam.set_instance_shader_parameter(&"age", _age * TICK)
	FxArt.erode(beam, gone)
	FxArt.erode(_glow, gone * 1.6)
	_dot.scale = Vector3.ONE * DOT_SIZE * 3.6 * maxf(1.0 - gone * 2.5, 0.01)
	_light.set_instance_shader_parameter(&"power", SHOT_LIGHT * (1.0 - gone) * (1.0 - gone))


func stop() -> void:
	for part: MeshInstance3D in [_light, beam, _glow, _dot]:
		part.visible = false


## De onde o feixe sai e onde termina, em metros no mundo.
func ends() -> Array[Vector3]:
	var half: Vector3 = beam.global_basis.z * 0.5
	return [beam.global_position - half, beam.global_position + half]


func _stretch(from: Vector3, to: Vector3, light: float) -> void:
	beam.visible = FxArt.stretch(beam, to, from, 1.0)
	beam.set_instance_shader_parameter(&"length_m", from.distance_to(to))
	beam.set_instance_shader_parameter(&"age", _age * TICK)
	var low: Vector3 = Vector3(from.x, FLOOR_HEIGHT, from.z)
	var end: Vector3 = Vector3(to.x, FLOOR_HEIGHT, to.z)
	_light.visible = FxArt.stretch(_light, low, end, FLOOR_WIDTH)
	_light.set_instance_shader_parameter(&"power", light)
