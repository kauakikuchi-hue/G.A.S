class_name TrainingDummy
extends CharacterBody3D
## Boneco de treino: apanha, pisca, é empurrado e congela no hitstop. Não ataca.

@export var friction: float = 22.0

var hitstop: HitstopClock = HitstopClock.new()
var hits_taken: int = 0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

@onready var _damageable: Damageable = $Damageable
@onready var _flash: HitFlash = $HitFlash


func _ready() -> void:
	_damageable.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	if hitstop.tick():
		return
	velocity = MovementMath.step_velocity(velocity, Vector3.ZERO, friction, friction, delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


func _on_damaged(attack: AttackData, direction: Vector3, _point: Vector3) -> void:
	hits_taken += 1
	hitstop.add_frames(attack.hitstop_frames)
	velocity += direction * attack.knockback
	_flash.flash()
