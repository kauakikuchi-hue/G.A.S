class_name AgentSteps
extends AudioStreamPlayer
## Som dos passos, no ritmo do chão percorrido. Só se ouve bem o agente do jogador.

const STRIDE: float = 1.7
const OWN_DB: float = -20.0
const ALLY_DB: float = -34.0

var _walked: float = 0.0

@onready var _agent: AgentCube = get_parent() as AgentCube


func _ready() -> void:
	Sfx.dress(self, &"step")


## Troca o piso: madeira no clube, concreto na missão.
func set_ground(sound: StringName) -> void:
	Sfx.dress(self, sound)


func _physics_process(delta: float) -> void:
	if _agent.is_down() or _agent.is_dodging():
		return
	var speed: Vector3 = _agent.get_real_velocity()
	_walked += Vector2(speed.x, speed.z).length() * delta
	if _walked >= STRIDE:
		_walked = 0.0
		volume_db = OWN_DB if _agent.is_player else ALLY_DB
		play()
