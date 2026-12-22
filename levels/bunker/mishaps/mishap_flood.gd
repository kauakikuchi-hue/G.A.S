class_name MishapFlood
extends Mishap
## Alagamento: água no andar inteiro, passo lento e descargas marcadas no chão. A válvula
## escoa tudo.

const HOLD: float = 150.0
const SPEED: float = 0.78
const LEVEL: float = 0.022
const SHOCK_EVERY: int = 420
const WARNING: int = 72
const RADIUS: float = 2.6
const SHOCK: AttackData = preload("res://data/attack_shock.tres")

var _wait: int = SHOCK_EVERY
var _mark: GroundWarning
var _spot: Vector3 = Vector3.ZERO


func _start() -> void:
	_add_machine("pipe-large-valve.glb", FloorMap.FACTORY, Vector3(1.5, 1.5, 1.5))
	_add_station(0, HOLD)
	director.map.set_water(LEVEL)
	_slow(SPEED)
	_mark = GroundWarning.new()
	add_child(_mark)
	_mark.visible = false


func _stop() -> void:
	director.map.set_water(0.0)
	_slow(1.0)
	director.squad.hazard_radius = 0.0
	_mark.queue_free()


func _slow(amount: float) -> void:
	for agent: AgentCube in director.squad.members:
		agent.ground_speed = amount


func _physics_process(_delta: float) -> void:
	if not _running or director.is_resting():
		return
	_wait -= 1
	if _wait == WARNING:
		_spot = director.squad.player.global_position
		_mark.show_at(_spot, RADIUS)
		_mark.visible = true
		director.squad.hazard = _spot
		director.squad.hazard_radius = RADIUS
	elif _wait < WARNING and _wait > 0:
		_mark.set_progress(1.0 - float(_wait) / WARNING)
	elif _wait <= 0:
		_wait = SHOCK_EVERY
		_mark.visible = false
		director.squad.hazard_radius = 0.0
		_discharge()


## A corrente fere quem estiver na poça, amigo ou inimigo.
func _discharge() -> void:
	GasFx.ring(director, _spot, RADIUS, Color(1.0, 0.35, 0.25, 0.9))
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		var to: Vector3 = life.body().global_position - _spot
		to.y = 0.0
		if to.length() <= RADIUS and life.can_be_hit():
			life.take_hit(SHOCK, Vector3.ZERO, life.body().global_position + Vector3.UP * 0.5)
