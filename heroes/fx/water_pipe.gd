class_name WaterPipe
extends Node3D
## O cano que o Shark arrebenta ao chegar: a ponta torta no piso e o jato, que perde força enquanto
## a água toma o andar.

const SECONDS: float = 6.0
const JET_EVERY: float = 0.42

var _age: float = 0.0
var _next: float = 0.0


static func burst(parent: Node, at: Vector3) -> void:
	var pipe: WaterPipe = WaterPipe.new()
	parent.add_child(pipe)
	pipe.global_position = Vector3(at.x, 0.0, at.z)


func _ready() -> void:
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = Color(0.24, 0.23, 0.27)
	steel.metallic = 0.6
	steel.roughness = 0.45
	_tube(steel, 0.17, 0.75, Vector3(0.0, 0.2, 0.0), Vector3(0.0, 0.0, 0.3))
	_tube(steel, 0.23, 0.12, Vector3(-0.1, 0.52, 0.0), Vector3(0.0, 0.0, 0.3))


func _tube(skin: Material, wide: float, tall: float, at: Vector3, turn: Vector3) -> void:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = wide
	shape.bottom_radius = wide
	shape.height = tall
	shape.material = skin
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	node.rotation = turn
	add_child(node)


func _process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS or _age < _next:
		return
	_next = _age + JET_EVERY
	var power: float = lerpf(0.95, 0.4, _age / SECONDS)
	WaterBurst.rise(self, global_position, Vector3.LEFT * 0.4, power)
