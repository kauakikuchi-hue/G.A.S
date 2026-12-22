class_name HitFlash
extends Node
## Pisca uma malha de branco e a amassa por um instante, para confirmar o acerto.

const FLASH_FRAMES: int = 5
const SQUASH: Vector3 = Vector3(1.35, 0.65, 1.35)

@export var mesh_path: NodePath

var _frames_left: int = 0
var _material: StandardMaterial3D = StandardMaterial3D.new()

@onready var _mesh: MeshInstance3D = get_node(mesh_path)


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color.WHITE


func flash() -> void:
	_frames_left = FLASH_FRAMES
	_mesh.material_overlay = _material
	_mesh.scale = SQUASH


func _physics_process(_delta: float) -> void:
	_mesh.scale = _mesh.scale.lerp(Vector3.ONE, 0.2)
	if _frames_left <= 0:
		return
	_frames_left -= 1
	if _frames_left == 0:
		_mesh.material_overlay = null
