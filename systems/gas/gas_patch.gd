class_name GasPatch
extends Node3D
## Mancha de gás no chão. Fere quem pisa, menos quem a deixou.

const FADE_FRAMES: int = 30
const ALPHA: float = 0.45

var _owner_agent: AgentCube
var _attack: AttackData
var _left: int = 0
var _bite: int = 1
var _mat: StandardMaterial3D = GasFx.material(Color(GasFx.COLOR, ALPHA))
## Próximo quadro de vida em que cada alvo pode apanhar de novo.
var _next_hit: Dictionary = {}


func setup(agent: AgentCube, attack: AttackData, life: int, bite_frames: int) -> void:
	_owner_agent = agent
	_attack = attack
	_left = life
	_bite = bite_frames


func _ready() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = _attack.reach
	disc.bottom_radius = _attack.reach
	disc.height = 0.04
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = disc
	node.material_override = _mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = 0.04
	add_child(node)


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left <= 0 or not is_instance_valid(_owner_agent):
		queue_free()
		return
	_mat.albedo_color.a = ALPHA * minf(float(_left) / FADE_FRAMES, 1.0)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit() or target.body() == _owner_agent:
			continue
		var reach: float = _attack.reach + target.extra_radius
		if global_position.distance_to(target.body().global_position) > reach:
			continue
		var next: int = _next_hit.get(target, _left)
		if _left <= next:
			_next_hit[target] = _left - _bite
			var point: Vector3 = target.body().global_position + Vector3.UP * 0.2
			target.take_hit(_attack, Vector3.ZERO, point)
