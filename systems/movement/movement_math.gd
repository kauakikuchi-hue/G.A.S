class_name MovementMath
extends RefCounted
## Contas de movimento sem nada visual, para testar sem cena.

## Altura em que o corpo já conta como no chão: todos os mapas são planos.
const GROUND_SLACK: float = 0.03


## Converte a entrada da tela (x direita, y para baixo) em direção no chão do mundo,
## de acordo com o giro da câmera isométrica. "Para cima" na tela afasta da câmera.
static func input_to_world(input: Vector2, camera_yaw_deg: float) -> Vector3:
	var clamped: Vector2 = input.limit_length(1.0)
	var yaw: float = deg_to_rad(camera_yaw_deg)
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var right: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	return right * clamped.x + forward * -clamped.y


## Aproxima a velocidade horizontal da desejada, acelerando ou freando sem passar do alvo.
static func step_velocity(
	current: Vector3, wanted: Vector3, accel: float, decel: float, delta: float
) -> Vector3:
	var flat_current: Vector3 = Vector3(current.x, 0.0, current.z)
	var flat_wanted: Vector3 = Vector3(wanted.x, 0.0, wanted.z)
	var rate: float = accel if flat_wanted.length() > flat_current.length() else decel
	var next: Vector3 = flat_current.move_toward(flat_wanted, rate * delta)
	return Vector3(next.x, current.y, next.z)


## Velocidade de queda deste quadro. Espremido entre parede e corpos, a física deixa de ver
## o chão: quem já está na altura dele não cai, senão congela no lugar.
static func fall(body: CharacterBody3D, gravity: float, delta: float) -> float:
	if body.is_on_floor():
		return body.velocity.y
	if body.global_position.y < GROUND_SLACK:
		return 0.0
	return body.velocity.y - gravity * delta
