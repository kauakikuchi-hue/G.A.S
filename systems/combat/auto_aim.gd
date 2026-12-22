class_name AutoAim
extends RefCounted
## Escolha do alvo da mira automática. Só contas, para testar sem cena.


## Índice do melhor alvo em `positions`, ou -1. Junta distância e ângulo com a frente.
static func pick(
	origin: Vector3, facing: Vector3, positions: Array[Vector3], s: AimSettings
) -> int:
	var best: int = -1
	var best_score: float = INF
	for i: int in positions.size():
		var to: Vector3 = positions[i] - origin
		to.y = 0.0
		var dist: float = to.length()
		if dist > s.assist_range or dist < 0.001:
			continue
		var score: float = dist + facing.angle_to(to) / PI * s.angle_bias
		if score < best_score:
			best = i
			best_score = score
	return best
