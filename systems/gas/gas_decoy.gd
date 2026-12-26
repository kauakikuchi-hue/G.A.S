class_name GasDecoy
extends Node3D
## O Sósia: a nuvem com a forma do agente que fica onde ele inalou. Os mutantes a escolhem no
## lugar da equipe e batem em fumaça.

const FADE_FRAMES: int = 24
const LOOSEN_EVERY: int = 10
## Quadros entre uma bola de fumaça e outra.
const PUFF_EVERY: int = 9
const STRIKERS: int = 4
const ALPHA: float = 0.85

var life: Damageable = Damageable.new()

var _sight: float = 9.0
var _left: int = 0
var _age: int = 0
var _shape: Node3D
var _mat: StandardMaterial3D = GasFx.material(Color(ReactionFx.HOT, ALPHA))


static func leave(agent: AgentCube, aggro: float, sight: float) -> GasDecoy:
	var decoy: GasDecoy = GasDecoy.new()
	decoy._sight = sight
	decoy.life.name = "Damageable"
	decoy.life.team = Damageable.Team.AGENT
	decoy.life.aggro = aggro
	decoy.life.max_attackers = STRIKERS
	# Fumaça: o golpe passa por dentro.
	decoy.life.shielded = true
	decoy.add_child(decoy.life)
	agent.get_parent().add_child(decoy)
	decoy.global_position = agent.global_position
	decoy._shape = ReactionFx.shape(agent, decoy._mat)
	decoy._mat.albedo_color.a = ALPHA
	return decoy


## Começa a se desfazer.
func fade() -> void:
	if _left == 0:
		_left = FADE_FRAMES
		life.health = 0.0


func _physics_process(_delta: float) -> void:
	_age += 1
	if _age % PUFF_EVERY == 1:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _age * 1.7) * 0.4
		var from: Vector3 = global_position + out + Vector3.UP * 0.2
		var up: Vector3 = Vector3.UP * 0.9 + out * 0.6
		var size: Vector3 = Vector3.ONE * 0.75
		FxDrift.throw(get_parent(), FxArt.PUFF, ReactionFx.SMOKE, from, up, size, 0.8, 1.0)
	if life.is_alive() and _age % LOOSEN_EVERY == 1:
		_call_attention()
	if _left > 0:
		_left -= 1
		_mat.albedo_color.a = ALPHA * _left / FADE_FRAMES
		if _left == 0:
			_shape.queue_free()
			queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_shape):
		_shape.queue_free()


## Quem estava ocupado com um aliado larga dele e olha para cá.
func _call_attention() -> void:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy and not enemy.asleep and enemy.is_alive():
			if enemy.global_position.distance_to(global_position) <= _sight:
				enemy.hold.loosen()
