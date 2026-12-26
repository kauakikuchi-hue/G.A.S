class_name SimClock
extends RefCounted
## O relógio das regras, em quadros. No online começa do zero em todas as máquinas juntas.

static var _start: int = 0


static func now() -> int:
	return Engine.get_physics_frames() - _start


static func restart() -> void:
	_start = Engine.get_physics_frames()
	SlowTime.stop()


## Um sorteador novo. A semente sai do sorteio geral, que no online é igual em todas as máquinas.
static func dice() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = randi()
	return rng
