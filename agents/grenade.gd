class_name Grenade
extends Node3D
## Granada do 4: voa em arco, avisa o círculo no chão e estoura. Fere aliados também.

const RADIUS: float = 2.4
const FUSE: int = 45
const HIT: AttackData = preload("res://data/attack_grenade.tres")

var _from: Vector3
var _to: Vector3
var _attack: AttackData
var _frame: int = 0
var _tint: Color = HitSpark.COLOR_PLAYER
var _reach: float = RADIUS
var _thrower: AgentCube


static func throw(agent: AgentCube, spot: Vector3, damage: float) -> void:
	Grenade.new()._launch(agent, spot, HIT, damage)


func _launch(agent: AgentCube, spot: Vector3, hit: AttackData, damage: float) -> void:
	_from = agent.global_position + Vector3.UP * 0.8
	_to = spot
	_thrower = agent
	_attack = hit.duplicate() as AttackData
	_attack.damage = damage * agent.skills.power()
	agent.get_parent().add_child(self)
	global_position = _from


func _ready() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.18
	ball.height = 0.36
	_part(ball, Vector3.ZERO, Color(_tint, 1.0), false)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = _reach
	disc.bottom_radius = _reach
	disc.height = 0.02
	_part(disc, _to + Vector3.UP * 0.04, Color(_tint, 0.25), true)


func _physics_process(_delta: float) -> void:
	_frame += 1
	var t: float = minf(float(_frame) / FUSE, 1.0)
	global_position = _from.lerp(_to, t) + Vector3.UP * sin(PI * t) * 2.0
	if _frame >= FUSE:
		_explode()


func _explode() -> void:
	Sfx.once(get_parent(), &"blast", -3.0)
	GasFx.ring(get_parent(), _to, RADIUS, Color(HitSpark.COLOR_PLAYER, 0.9))
	GasPatch.light(get_tree(), _to, RADIUS)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit():
			continue
		var to: Vector3 = target.body().global_position - _to
		to.y = 0.0
		if to.length() > RADIUS + target.extra_radius:
			continue
		var dir: Vector3 = to.normalized() if to.length() > 0.05 else Vector3.FORWARD
		var point: Vector3 = target.body().global_position + Vector3.UP * 0.4
		target.take_hit(_attack, dir, point, 1.0, _thrower)
	queue_free()


func _part(mesh: Mesh, at: Vector3, color: Color, fixed: bool) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = GasFx.material(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = fixed
	add_child(node)
	if fixed:
		node.global_position = at
