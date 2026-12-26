class_name ModuleWounded
extends TeamModule
## Ferido crítico: um agente de outra equipe. Só o 5 sabe o que fazer; enquanto ele trabalha,
## o barulho atrai inimigos e os outros defendem.

const KIND: WorkKind = preload("res://data/work/ferido.tres")
const BAG: PackedScene = preload("res://agents/agent_5/medic_bag.glb")
const NOISE_AT: float = 0.12
const VISITORS: int = 3
const REWARD: int = 45
const HEAL: float = 40.0

var _station: Station
var _bag: Node3D = BAG.instantiate()
var _heard: bool = false


func _ready() -> void:
	_station = _add_station(KIND)
	global_position = _station.place.middle()
	var body: Node3D = Clue.fallen(Vector3.ZERO, 0.0)
	_station.prop.add_child(body)
	_bag.visible = false
	_station.prop.add_child(_bag)
	_station.raise_plate()
	_station.done.connect(_saved)


func _physics_process(_delta: float) -> void:
	# A maleta só aparece no chão quando o 5 começa.
	_bag.visible = _bag.visible or _station.is_busy()
	if not _heard and _station.progress() > NOISE_AT:
		_heard = true
		director.call_reinforcements(VISITORS)


func _saved() -> void:
	Coin.drop(director, _station.spot.global_position, REWARD, director.squad.player)
	GasFx.ring(director, global_position, 5.0, GasFx.TECH)
	for agent: AgentCube in director.squad.standing():
		agent.damageable.heal(HEAL)
	queue_free()
