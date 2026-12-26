class_name SquadOrders
extends Node3D
## Ordens do jogador para os aliados. Passam pelo 1: sem ele de pé, ninguém obedece e
## todos voltam a acompanhar. Repetir a ordem a desfaz.

enum Kind { FOLLOW, FOCUS, ADVANCE, RETREAT, DEFEND }

const ACTIONS: Dictionary = {
	Kind.FOCUS: &"order_focus",
	Kind.ADVANCE: &"order_advance",
	Kind.RETREAT: &"order_retreat",
	Kind.DEFEND: &"order_defend",
}
const NAMES: Dictionary = {
	Kind.FOLLOW: "",
	Kind.FOCUS: "FOCAR",
	Kind.ADVANCE: "AVANÇAR",
	Kind.RETREAT: "RECUAR",
	Kind.DEFEND: "DEFENDER",
}
const COLOR: Color = Color(0.9, 0.885, 0.92, 0.9)

## Com o cursor em cima de um caído, a ordem era para ele: ninguém inala no lugar.
const GRAB: float = 1.6

var kind: Kind = Kind.FOLLOW
## Alvo da ordem de focar.
var target: Damageable
## Lugar da ordem de defender.
var point: Vector3 = Vector3.ZERO

var _squad: Squad
var _ring: MeshInstance3D = MeshInstance3D.new()
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Orders"


func _ready() -> void:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.outer_radius = 1.15
	mesh.inner_radius = 1.0
	mesh.rings = 32
	mesh.ring_segments = 4
	mesh.material = GasFx.material(COLOR)
	_ring.mesh = mesh
	_ring.top_level = true
	_ring.visible = false
	_ring.scale = Vector3(1.0, 0.05, 1.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	Sfx.dress(_sfx, &"order", -6.0)
	add_child(_sfx)


func title() -> String:
	return NAMES[kind]


## Dá a ordem. Falso se o 1 está no chão ou se não há alvo para focar.
func give(wanted: Kind) -> bool:
	if _squad.leader_ability() == null:
		_click(0.5)
		return false
	if wanted == kind:
		clear()
		_click(0.8)
		return true
	var found: Damageable = _aimed_enemy() if wanted == Kind.FOCUS else null
	if wanted == Kind.FOCUS and found == null:
		_click(0.5)
		return false
	kind = wanted
	target = found
	point = _squad.player.global_position
	_squad.player.idle.act()
	_squad.leader_ability().rally_squad()
	_squad.leader_ability().point()
	_click(1.3)
	return true


## Manda um aliado inalar: o que o jogador aponta ou, sem mira, o mais perto que possa. Quem paga é
## ele, e quem é de outra pessoa também obedece. Falso se o 1 está no chão ou se ele não pode.
func order_gas() -> bool:
	var ally: AgentCube = _aimed_ally()
	if _squad.leader_ability() == null or ally == null or not ally.gas.can_inhale():
		_click(0.5)
		return false
	_squad.player.idle.act()
	_squad.leader_ability().rally_squad()
	_squad.leader_ability().point()
	ally.gas.request()
	_click(1.3)
	return true


func clear() -> void:
	kind = Kind.FOLLOW
	target = null


## Quanto o aliado pode se afastar do lugar dele para lutar.
func leash() -> float:
	match kind:
		Kind.FOCUS, Kind.ADVANCE:
			return _squad.data.advance_leash
		Kind.RETREAT:
			return _squad.data.retreat_leash
		Kind.DEFEND:
			return _squad.data.defend_leash
	return _squad.formation().leash


## Se o aliado vai até o inimigo, em vez de atirar do lugar dele.
func chases() -> bool:
	return kind == Kind.FOCUS or kind == Kind.ADVANCE


func _physics_process(_delta: float) -> void:
	if _squad.player.is_player:
		for wanted: Kind in ACTIONS:
			if Pilot.main().just_pressed(ACTIONS[wanted]):
				give(wanted)
		if _asks_gas():
			order_gas()
	if kind == Kind.FOCUS and not (is_instance_valid(target) and target.is_alive()):
		clear()
	if _squad.leader_ability() == null:
		clear()
	_ring.visible = kind == Kind.FOCUS or kind == Kind.DEFEND
	if _ring.visible:
		var spot: Vector3 = target.body().global_position if kind == Kind.FOCUS else point
		_ring.global_position = Vector3(spot.x, 0.05, spot.z)


## O inimigo mais perto de para onde o jogador aponta; o ângulo pesa mais que a distância.
func _aimed_enemy() -> Damageable:
	var from: Vector3 = _squad.player.global_position
	var dir: Vector3 = (_squad.player.get_node("Aim") as AgentAim).direction()
	var best: Damageable = null
	var best_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: Damageable = node as Damageable
		if enemy == null or enemy.team != Damageable.Team.ENEMY or not enemy.is_alive():
			continue
		var to: Vector3 = enemy.body().global_position - from
		to.y = 0.0
		var score: float = dir.angle_to(to) * 8.0 + to.length() * 0.3
		if score < best_score:
			best = enemy
			best_score = score
	return best


## A tecla própria ou, no controle, Marcar segurado + Gás.
func _asks_gas() -> bool:
	var pilot: Pilot = Pilot.main()
	return (
		pilot.just_pressed(&"order_gas") or (pilot.pressed(&"mark") and pilot.just_pressed(&"gas"))
	)


func _aimed_ally() -> AgentCube:
	var pointed: Variant = (_squad.player.get_node("Aim") as AgentAim).pointed_spot()
	var spot: Vector3 = pointed if pointed != null else _squad.player.global_position
	var best: AgentCube = null
	var best_dist: float = INF
	for ally: AgentCube in _squad.members:
		var to: Vector3 = ally.global_position - spot
		var dist: float = Vector2(to.x, to.z).length()
		if ally == _squad.player or _squad.is_lost(ally) or dist >= best_dist:
			continue
		if ally.is_down() and (pointed == null or dist > GRAB):
			continue
		if pointed == null and not ally.gas.can_inhale():
			continue
		best = ally
		best_dist = dist
	return best


func _click(pitch: float) -> void:
	_sfx.pitch_scale = pitch
	_sfx.play()
