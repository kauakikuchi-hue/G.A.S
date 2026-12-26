class_name FinalFight
extends Node3D
## A sala do vilão: ele e os reféns.

const CIVILIANS: int = 3
const REWARD: int = 40

var director: BunkerDirector
var villain: EnemyBoss
var saved: int = 0

var _cell: Vector2i
var _civilians: Array[Civilian] = []


func setup(new_director: BunkerDirector, new_villain: EnemyBoss, cell: Vector2i) -> void:
	director = new_director
	villain = new_villain
	_cell = cell


func _ready() -> void:
	var corners: Array[Vector3] = [
		Vector3(-5.5, 0, -5.5), Vector3(5.5, 0, -5.5), Vector3(-5.5, 0, 5.5)
	]
	for i: int in CIVILIANS:
		var civilian: Civilian = Civilian.new().setup(director.squad, way_out(), i)
		civilian.position = PathGrid.current.free_spot(center(), center() + corners[i])
		# De frente para a sala: de lado, os braços atravessam os sacos de areia.
		civilian.rotation.y = atan2(-corners[i].x, -corners[i].z)
		civilian.rescued.connect(_on_rescued.bind(civilian))
		add_child(civilian)
		_civilians.append(civilian)


func center() -> Vector3:
	return FloorMap.center_of(_cell)


## Porta por onde os reféns saem.
func way_out() -> Vector3:
	var next: Vector2i = director.plan.neighbors(_cell)[0]
	return center() + (FloorMap.center_of(next) - center()).normalized() * 7.4


func nearest_civilian(from: Vector3) -> Civilian:
	var best: Civilian = null
	for civilian: Civilian in _civilians:
		if not civilian.is_waiting():
			continue
		if (
			best == null
			or (from.distance_to(civilian.global_position) < from.distance_to(best.global_position))
		):
			best = civilian
	return best


## Quem ainda não tinha saído não sai mais. Os que saíram continuam salvos.
func lose_hostages() -> void:
	for civilian: Civilian in _civilians:
		civilian.die()
	_civilians.clear()


func _on_rescued(civilian: Civilian) -> void:
	_civilians.erase(civilian)
	saved += 1
	Coin.drop(director, director.squad.player.global_position, REWARD, director.squad.player)
