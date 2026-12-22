class_name MutantCloud
extends Node3D
## Nuvem que o gás de um agente deixa quando o 5 o levanta. Não fere ninguém: cada mutante
## que pisa nela pode mudar, uma vez por nuvem.

const DATA: MutationData = preload("res://data/mutation.tres")
const FADE_FRAMES: int = 45
const PUFFS: int = 7

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _left: int = DATA.cloud_frames
var _tried: Array[int] = []
var _mat: StandardMaterial3D = GasFx.material(Color(GasFx.COLOR, 0.3))
var _puffs: Array[MeshInstance3D] = []


static func leave(parent: Node, spot: Vector3) -> MutantCloud:
	var cloud: MutantCloud = MutantCloud.new()
	parent.add_child(cloud)
	cloud.global_position = Vector3(spot.x, 0.0, spot.z)
	return cloud


func _ready() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = DATA.cloud_radius
	disc.bottom_radius = DATA.cloud_radius
	disc.height = 0.04
	_part(disc, Vector3.UP * 0.05)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.55
	ball.height = 1.1
	for i: int in PUFFS:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / PUFFS)
		var far: float = DATA.cloud_radius * (0.45 if i % 2 == 0 else 0.75)
		_puffs.append(_part(ball, out * far + Vector3.UP * 0.4))


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()
		return
	_mat.albedo_color.a = 0.3 * minf(float(_left) / FADE_FRAMES, 1.0)
	for i: int in _puffs.size():
		_puffs[i].position.y = 0.4 + 0.15 * sin(_left * 0.05 + i)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or _tried.has(enemy.get_instance_id()) or not enemy.can_mutate():
			continue
		var to: Vector3 = enemy.global_position - global_position
		if Vector2(to.x, to.z).length() > DATA.cloud_radius:
			continue
		if EnemyMutation.alive_in(get_tree()) >= DATA.max_alive:
			return
		_tried.append(enemy.get_instance_id())
		if rng.randf() < DATA.chance:
			enemy.mutate()


func _part(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	return node
