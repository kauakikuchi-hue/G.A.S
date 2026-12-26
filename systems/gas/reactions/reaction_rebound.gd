class_name ReactionRebound
extends GasReaction
## Rebatida: com o Pulso ativo, o tiro que chega no agente volta para quem atirou.

## Quantas vezes o dano que ele traria.
@export var power_back: float = 1.0

## Tiros que ainda vão chegar em quem atirou: [atirador, golpe, direção].
var _back: Array[Array] = []


func tick(agent: AgentCube, _frame: int) -> void:
	for shot: Array in _back:
		if not is_instance_valid(shot[0]):
			continue
		var shooter: EnemyCube = shot[0]
		if not shooter.life.can_be_hit():
			continue
		var spot: Vector3 = shooter.middle()
		shooter.life.take_hit(shot[1] as AttackData, shot[2] as Vector3, spot, power_back, agent)
		HitSpark.spawn(agent.get_parent(), spot, GasFx.COLOR, 1.6, shot[2] as Vector3)
	_back.clear()


func swallows(agent: AgentCube, attack: AttackData, direction: Vector3, by: Node3D) -> bool:
	var shooter: EnemyCube = by as EnemyCube
	if not attack.is_shot or shooter == null:
		return false
	var world: Node = agent.get_parent()
	var front: Vector3 = agent.global_position + CHEST - direction * 0.8
	var back: Vector3 = shooter.middle()
	# Arcos de onda na frente do peito, e o tiro de volta por cima da linha em que veio.
	var side: Vector3 = direction.cross(Vector3.UP)
	for i: int in 3:
		var arc: Vector3 = front - direction * 0.45 * i
		var half: Vector3 = side * (0.55 + 0.3 * i)
		var bow: Vector3 = arc - direction * 0.3
		ReactionFx.stroke(world, bow, arc + half, ReactionFx.PALE, 0.4, 0.5)
		ReactionFx.stroke(world, bow, arc - half, ReactionFx.PALE, 0.4, 0.5)
	ReactionFx.burst(world, front, ReactionFx.HOT, 2.2)
	ReactionFx.stroke(world, back, front, ReactionFx.HOT, 0.7, 0.45)
	ReactionFx.stroke(world, back, front, Color.WHITE, 0.25, 0.35)
	# Ele ainda está no meio do disparo: apanha no próximo quadro.
	_back.append([shooter, attack, -direction])
	Sfx.once(world, &"block", 0.0)
	Sfx.once(world, &"laser", -10.0)
	if agent.get_camera():
		agent.get_camera().add_trauma(0.3, direction)
	return true
