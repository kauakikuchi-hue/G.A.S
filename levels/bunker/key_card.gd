class_name KeyCard
extends Node3D
## Cartão da porta trancada: gira na cabeça de quem o carrega e cai quando ele morre.

signal taken

const REACH: float = 1.4

var carrier: EnemyCube

var _squad: Squad


func setup(squad: Squad, owner_enemy: EnemyCube) -> KeyCard:
	_squad = squad
	carrier = owner_enemy
	return self


func _ready() -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.5, 0.34, 0.05)
	mesh.material = GasFx.material(Color(ShopStand.TECH, 1.0))
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)


func _physics_process(delta: float) -> void:
	rotation.y += delta * 3.0
	if is_instance_valid(carrier) and carrier.is_alive():
		global_position = (carrier.global_position + Vector3.UP * (carrier.stats.body_size.y + 0.6))
		visible = carrier.visible
		return
	visible = true
	global_position.y = 0.7
	for agent: AgentCube in _squad.standing():
		var to: Vector3 = agent.global_position - global_position
		if Vector2(to.x, to.z).length() <= REACH:
			taken.emit()
			queue_free()
			return
