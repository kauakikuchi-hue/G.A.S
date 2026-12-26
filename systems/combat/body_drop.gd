class_name BodyDrop
extends RefCounted
## Quem cai tomba para longe do golpe, e o ponto dele vai junto: sai dos pés e termina no meio
## do corpo deitado. Assim a marca, o alcance e o tiro final ficam onde o corpo está.

## Quadros até o corpo assentar no chão.
const FRAMES: int = 24
## Parte de "levantar" em que o corpo volta para cima do ponto.
const UP_BY: float = 0.66
const HEIGHT: Vector3 = Vector3(0.0, 0.6, 0.0)

## Para onde o corpo tomba.
var toward: Vector3 = Vector3.ZERO
## Onde ele estava de pé.
var stood: Vector3 = Vector3.ZERO

var _back: float = 0.0
var _slide: float = 0.0
var _age: int = FRAMES


## `back` é a distância dos pés até o meio do corpo deitado. Parede atrás encurta o caminho.
func start(body: Node3D, direction: Vector3, back: float, radius: float) -> void:
	toward = direction
	stood = body.global_position
	_back = back
	_slide = _room(body.get_world_3d().direct_space_state, radius)
	_age = 0


## Um quadro tombando. Devolve onde o ponto está agora.
func step() -> Vector3:
	_age = mini(_age + 1, FRAMES)
	return stood + toward * _slide * _share()


## Onde o ponto termina.
func rest() -> Vector3:
	return stood + toward * _slide


## De onde desenhar o corpo a partir do ponto; `rising` vai de 0 a 1 enquanto levanta.
func offset(rising: float) -> Vector3:
	return -toward * _back * _share() * (1.0 - smoothstep(0.0, UP_BY, rising))


## Quanto já tombou, começando e assentando devagar.
func _share() -> float:
	var done: float = float(_age) / FRAMES
	return smoothstep(0.0, 1.0, done)


## Quanto dá para tombar antes da parede, contando a cabeça, que passa do meio do corpo.
func _room(space: PhysicsDirectSpaceState3D, radius: float) -> float:
	if _back <= 0.0:
		return 0.0
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = minf(radius, HEIGHT.y * 0.9)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, stood + HEIGHT)
	query.motion = toward * _back * 2.0
	query.collision_mask = WallSteer.WALLS
	var free: float = space.cast_motion(query)[0] * 2.0
	return clampf(free - 1.0, 0.0, 1.0) * _back
