class_name Station
extends Node3D
## Ponto de trabalho: enche enquanto alguém fica em cima. Com número, só aquele agente sabe
## fazer, e a IA dele vai sozinha quando o jogador chega perto. Se ele está no chão, qualquer
## um faz, bem mais devagar.

signal done

const RADIUS: float = 1.1
## Perto disto do jogador, o número certo é chamado; num módulo, a sala inteira.
const CALL_DISTANCE: float = 8.0
const ROOM_DISTANCE: float = 13.0
const SLOW: float = 0.3
const DECAY: float = 0.5

## 0 = qualquer agente.
var number: int = 0
var hold_frames: float = 90.0
var enabled: bool = true
## Só pessoas mexem: aliado em formação que pisa aqui não conta.
var people_only: bool = false
var call_distance: float = CALL_DISTANCE
var color: Color = ShopStand.TECH

var _squad: Squad
var _hold: float = 0.0
var _finished: bool = false
var _calling: bool = false
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _label: Label3D = Label3D.new()


func setup(squad: Squad, who: int, frames: float) -> Station:
	_squad = squad
	number = who
	hold_frames = frames
	return self


func _ready() -> void:
	_ring = _disc(0.05, Color(color, 0.28))
	_fill = _disc(0.07, Color(color, 0.85))
	_label.text = str(number) if number > 0 else ""
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 96
	_label.outline_size = 22
	_label.pixel_size = 0.008
	_label.modulate = color
	_label.position.y = 2.2
	add_child(_label)
	_show_progress()


func _exit_tree() -> void:
	_call(false)


func progress() -> float:
	return _hold / hold_frames


func is_finished() -> bool:
	return _finished


func restart() -> void:
	_finished = false
	_hold = 0.0


func _physics_process(_delta: float) -> void:
	visible = enabled and not _finished
	if not visible:
		_call(false)
		return
	var speed: float = _work_speed()
	_hold = maxf(_hold + (speed if speed > 0.0 else -DECAY), 0.0)
	_call(_needs_help())
	_show_progress()
	if _hold >= hold_frames:
		_finished = true
		_call(false)
		done.emit()


## Quanto o trabalho anda neste quadro.
func _work_speed() -> float:
	var best: float = 0.0
	var people: Array[AgentCube] = _squad.party.people()
	for agent: AgentCube in _squad.standing():
		if people_only and agent not in people:
			continue
		if agent.is_dodging() or _flat_distance(agent) > RADIUS:
			continue
		if number == 0 or agent.number() == number:
			return 1.0
		if not _is_standing(number):
			best = SLOW
	return best


func _needs_help() -> bool:
	var people: Array[AgentCube] = _squad.party.people()
	if number == 0 or people.any(func(a: AgentCube) -> bool: return a.number() == number):
		return false
	var near: Callable = func(a: AgentCube) -> bool: return _flat_distance(a) <= call_distance
	return _is_standing(number) and people.any(near)


func _is_standing(who: int) -> bool:
	return _squad.standing().any(func(a: AgentCube) -> bool: return a.number() == who)


func _call(on: bool) -> void:
	if on:
		_squad.duties[number] = global_position
	elif _calling and _squad.duties.get(number, Vector3.INF) == global_position:
		_squad.duties.erase(number)
	_calling = on


func _flat_distance(agent: AgentCube) -> float:
	var to: Vector3 = agent.global_position - global_position
	return Vector2(to.x, to.z).length()


func _show_progress() -> void:
	var part: float = clampf(progress(), 0.0, 1.0)
	_fill.scale = Vector3(maxf(part, 0.001), 1.0, maxf(part, 0.001))


func _disc(height: float, tint: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = RADIUS
	mesh.bottom_radius = RADIUS
	mesh.height = 0.02
	mesh.radial_segments = 32
	mesh.material = GasFx.material(tint)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
