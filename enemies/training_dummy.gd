class_name TrainingDummy
extends CharacterBody3D
## Boneco de treino: apanha, pisca, é empurrado e congela no hitstop. Não ataca.

const FLASH_SECONDS: float = 0.07

@export var friction: float = 22.0

var hitstop: HitstopClock = HitstopClock.new()
var hits_taken: int = 0

var _flash_left: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

@onready var _mesh: MeshInstance3D = $Body/Mesh
@onready var _damageable: Damageable = $Damageable
@onready var _flash_mat: StandardMaterial3D = _make_flash_material()


func _ready() -> void:
	_damageable.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	_update_flash(delta)
	if hitstop.tick():
		return
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(
		Vector3.ZERO, friction * delta
	)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


func _on_damaged(attack: AttackData, direction: Vector3, _point: Vector3) -> void:
	hits_taken += 1
	hitstop.add_frames(attack.hitstop_frames)
	velocity += direction * attack.knockback
	_flash_left = FLASH_SECONDS
	_mesh.material_overlay = _flash_mat


func _update_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left -= delta
	if _flash_left <= 0.0:
		_mesh.material_overlay = null


func _make_flash_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	return mat
