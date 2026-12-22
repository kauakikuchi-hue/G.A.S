class_name CombatHud
extends CanvasLayer
## Borda vermelha de dano e número da onda.

const LOW_HEALTH: float = 0.3

@export var player_path: NodePath
@export var director_path: NodePath

var _hurt: float = 0.0

@onready var _overlay: ColorRect = $Hurt
@onready var _wave: Label = $Wave
@onready var _damageable: Damageable = get_node(player_path).get_node("Damageable")


func _ready() -> void:
	_damageable.damaged.connect(_on_damaged)
	var director: WaveDirector = get_node(director_path)
	director.wave_started.connect(_on_wave)


func _process(delta: float) -> void:
	_hurt = move_toward(_hurt, 0.0, delta * 2.2)
	var low: float = 0.0
	if _damageable.health <= _damageable.max_health * LOW_HEALTH:
		low = 0.3 + 0.12 * sin(Time.get_ticks_msec() / 130.0)
	(_overlay.material as ShaderMaterial).set_shader_parameter("strength", maxf(_hurt, low))


func _on_damaged(_attack: AttackData, _dir: Vector3, _point: Vector3) -> void:
	_hurt = 0.9


func _on_wave(number: int) -> void:
	_wave.text = "ONDA %d" % number
	_wave.pivot_offset = _wave.size * 0.5
	_wave.scale = Vector2.ONE * 1.8
	_wave.create_tween().tween_property(_wave, "scale", Vector2.ONE, 0.35)
