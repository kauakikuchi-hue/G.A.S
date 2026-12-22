class_name HeroQuickstep
extends Hero
## Tira os civis da sala primeiro. Agente a um triz de apanhar é puxado para longe, com o
## mundo parado em preto e branco. Quando não há ninguém em perigo, bate.

const CARRY_HEIGHT: float = 1.1
const PULL: float = 6.5
const PASS_BY: float = 3.0

var saves: int = 0

var _save_wait: int = 0
var _carrying: Civilian
var _trail: int = 0


func _act(delta: float) -> void:
	_save_wait = maxi(_save_wait - 1, 0)
	_trail += 1
	if _save_wait == 0 and _save_someone():
		return
	if _carry_civilian(delta):
		return
	if _wait > 0:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _trail * 0.045) * 4.2
		_run_to(_free(villain.global_position + side), data.speed, 0.2, delta)
		return
	_dash_through()


## O agente mais perto de apanhar; quem o jogador controla vem antes.
func _save_someone() -> bool:
	var team: Array[AgentCube] = squad.standing()
	team.erase(squad.player)
	if not squad.player.is_down():
		team.push_front(squad.player)
	for agent: AgentCube in team:
		if agent.is_dodging():
			continue
		var threat: EnemyCube = _threat_to(agent)
		if threat == null:
			continue
		_pull_out(agent, threat)
		return true
	return false


func _threat_to(agent: AgentCube) -> EnemyCube:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or not enemy.is_alive():
			continue
		var left: int = enemy.frames_to_hit(agent.damageable)
		if left >= 1 and left <= data.save_margin:
			return enemy
	return null


func _pull_out(agent: AgentCube, threat: EnemyCube) -> void:
	_save_wait = data.save_wait
	saves += 1
	var from: Vector3 = agent.global_position
	var spot: Vector3 = _free(from + threat.way_out(from) * PULL)
	if spot.distance_to(from) < PULL * 0.5:
		spot = _free(from - threat.way_out(from) * PULL)
	GasFx.bolt(get_parent(), global_position + Vector3.UP, from + Vector3.UP, data.color)
	_drop_civilian()
	global_position = Vector3(from.x, 0.0, from.z)
	_look(spot - from)
	_play("carry")
	RescueFlash.play(self)
	GasFx.bolt(get_parent(), from + Vector3.UP * 0.8, spot + Vector3.UP * 0.8, data.color)
	GasFx.bolt(get_parent(), from + Vector3.UP * 1.1, spot + Vector3.UP * 1.1, data.accent)
	agent.velocity = Vector3.ZERO
	agent.global_position = Vector3(spot.x, from.y, spot.z)
	global_position = Vector3(spot.x, 0.0, spot.z) + Vector3.RIGHT * 0.8


## Verdadeiro enquanto há civil para levar.
func _carry_civilian(delta: float) -> bool:
	if _carrying:
		if _run_to(fight.way_out(), data.carry_speed, 0.8, delta):
			_carrying.rescue()
			_carrying = null
		else:
			_carrying.global_position = global_position + Vector3.UP * CARRY_HEIGHT
			_streak()
		return true
	var next: Civilian = fight.nearest_civilian(global_position)
	if next == null:
		return false
	_streak()
	if _run_to(next.global_position, data.carry_speed, 0.7, delta):
		_carrying = next
		next.pick_up()
	return true


func _drop_civilian() -> void:
	if _carrying:
		_carrying.put_down(global_position)
		_carrying = null


## Atravessa o vilão e para do outro lado.
func _dash_through() -> void:
	var here: Vector3 = global_position
	var dir: Vector3 = villain.global_position - here
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
	_look(dir)
	_play("strike")
	_hit_villain(data.strike)
	var end: Vector3 = _free(villain.global_position + dir * PASS_BY)
	end.y = 0.0
	GasFx.bolt(get_parent(), here + Vector3.UP * 0.8, end + Vector3.UP * 0.8, data.color)
	GasFx.bolt(get_parent(), here + Vector3.UP * 1.1, end + Vector3.UP * 1.1, data.accent)
	global_position = end
	_wait = data.strike_wait


func _streak() -> void:
	if _trail % 5 == 0:
		var back: Vector3 = _body.global_basis.z * 1.4 + Vector3.UP * 0.8
		GasFx.bolt(
			get_parent(), global_position + Vector3.UP * 0.8, global_position + back, data.color
		)


func _free(spot: Vector3) -> Vector3:
	return PathGrid.current.free_spot(fight.center(), spot) if PathGrid.current else spot
