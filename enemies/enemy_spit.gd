class_name EnemySpit
extends Node3D
## A gosma que o chefe cospe: uma bola que treme no ar e as gotas que ficam para trás. Cai no
## quadro do dano; o golpe mesmo é do chefe.

const LOOK: Shader = preload("res://enemies/fx/spit.gdshader")
const TICK: float = 1.0 / 60.0
const ARC: float = 3.0
const SIZE: float = 0.75
## Atraso de cada gota, em fração do voo, e o tamanho dela.
const DROPS: Array[Vector2] = [Vector2(0.05, 0.6), Vector2(0.09, 0.4), Vector2(0.13, 0.24)]

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _frames: int = 1
var _frame: int = 0
var _balls: Array[MeshInstance3D] = []


static func throw(parent: Node, from: Vector3, to: Vector3, frames: int, color: Color) -> EnemySpit:
	var spit: EnemySpit = EnemySpit.new()
	spit._from = from
	spit._to = to
	spit._frames = maxi(frames, 1)
	parent.add_child(spit)
	var shape: SphereMesh = SphereMesh.new()
	shape.radial_segments = 20
	shape.rings = 10
	for i: int in DROPS.size() + 1:
		var ball: MeshInstance3D = FxArt.card(LOOK, color)
		ball.mesh = shape
		ball.scale = Vector3.ONE * SIZE * (1.0 if i == 0 else DROPS[i - 1].y)
		spit.add_child(ball)
		spit._balls.append(ball)
	spit._place()
	return spit


func _physics_process(_delta: float) -> void:
	if SlowTime.skips():
		return
	_frame += 1
	if _frame > _frames:
		HitSpark.spawn(get_parent(), _to + Vector3.UP * 0.2, EnemyCube.SPARK_COLOR, 1.8)
		queue_free()
		return
	_place()


func _place() -> void:
	for i: int in _balls.size():
		var late: float = 0.0 if i == 0 else DROPS[i - 1].x
		var t: float = maxf(float(_frame) / _frames - late, 0.0)
		_balls[i].global_position = _from.lerp(_to, t) + Vector3.UP * ARC * sin(PI * t)
		_balls[i].set_instance_shader_parameter(&"age", _frame * TICK)
