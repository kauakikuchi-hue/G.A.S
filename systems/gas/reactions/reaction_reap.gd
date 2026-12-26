class_name ReactionReap
extends GasReaction
## Ceifa: atravessar um inimigo renova a esquiva e o deixa marcado; o próximo golpe ou tiro do
## agente nele derruba.

@export var down_frames: int = 110

var _marks: Dictionary[Damageable, ReactionMark] = {}


func struck(agent: AgentCube, target: Damageable) -> void:
	if not target.body() is EnemyCube:
		return
	(agent.get_node("Dodge") as AgentDodge).renew()
	if target.is_alive() and not is_instance_valid(_marks.get(target)):
		_marks[target] = ReactionMark.put(target)
	var world: Node = agent.get_parent()
	ReactionFx.slash(world, target.body().global_position + CHEST, ReactionFx.HOT, 2.4)
	Sfx.once(world, &"swing", -4.0)


func landed(agent: AgentCube, target: Damageable, _melee: bool) -> void:
	if not is_instance_valid(_marks.get(target)):
		return
	_marks[target].queue_free()
	_marks.erase(target)
	if not target.is_alive():
		return
	knock_down(target, way_to(agent, target), down_frames)
	var world: Node = agent.get_parent()
	var spot: Vector3 = target.body().global_position + CHEST
	ReactionFx.slash(world, spot, Color.WHITE, 2.8)
	ReactionFx.burst(world, spot, ReactionFx.HOT, 2.2)
	Sfx.once(world, &"tear", -4.0)


func ended(_agent: AgentCube, _cut: bool) -> void:
	for mark: Variant in _marks.values():
		if is_instance_valid(mark):
			(mark as Node).queue_free()
	_marks.clear()
