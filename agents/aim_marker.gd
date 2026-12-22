class_name AimMarker
extends Node3D
## Mostra para onde o jogador mira: seta no chão e círculo no alvo automático.

var _arrow: MeshInstance3D = MeshInstance3D.new()
var _target_ring: MeshInstance3D = MeshInstance3D.new()

@onready var _agent: AgentCube = get_parent() as AgentCube
@onready var _aim: AgentAim = $"../Aim"


func _ready() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = HitSpark.COLOR_PLAYER
	var tip: PrismMesh = PrismMesh.new()
	tip.size = Vector3(0.42, 0.36, 0.02)
	tip.material = mat
	_setup(_arrow, tip)
	var ring: TorusMesh = TorusMesh.new()
	ring.outer_radius = 0.95
	ring.inner_radius = 0.88
	ring.rings = 32
	ring.ring_segments = 4
	ring.material = mat
	_setup(_target_ring, ring)
	_target_ring.scale = Vector3(1.0, 0.05, 1.0)


func _setup(node: MeshInstance3D, mesh: Mesh) -> void:
	node.mesh = mesh
	node.top_level = true
	node.visible = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _physics_process(_delta: float) -> void:
	var on: bool = _agent.is_player and not _agent.is_down()
	_arrow.visible = on
	_target_ring.visible = false
	if not on:
		return
	var dir: Vector3 = _aim.direction()
	_arrow.global_position = _agent.global_position + dir * 1.15 + Vector3.UP * 0.05
	# O bico do prisma aponta para +Y local: deita na direção da mira.
	_arrow.global_basis = Basis(dir.cross(Vector3.UP), dir, Vector3.UP)
	if _aim.uses_pointer:
		return
	var target: Node3D = _aim.find_target()
	if target:
		_target_ring.visible = true
		_target_ring.global_position = target.global_position + Vector3.UP * 0.04
