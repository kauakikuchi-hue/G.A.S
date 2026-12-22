class_name AgentLook
extends Node3D
## Escolhe o corpo animado pelo número do agente e o troca quando o número muda.
## Número sem corpo próprio continua com o cubo.

## Corpo de cada número, do 1 ao 5.
@export var bodies: Array[PackedScene] = []

var _model: AgentModel
var _number: int = 0

@onready var _agent: AgentCube = get_parent() as AgentCube


func _ready() -> void:
	_dress()


func _physics_process(_delta: float) -> void:
	if _agent.number() != _number:
		_dress()


## O corpo atual, ou nada quando é o cubo.
func model() -> AgentModel:
	return _model


func is_shown() -> bool:
	return _model != null


func muzzle_position() -> Vector3:
	return _model.muzzle_position()


func leave_ghost(mat: StandardMaterial3D) -> Node3D:
	return _model.leave_ghost(mat)


func _dress() -> void:
	_number = _agent.number()
	if _model:
		_model.take_off()
		_model = null
	if _number < 1 or _number > bodies.size() or bodies[_number - 1] == null:
		return
	_model = bodies[_number - 1].instantiate() as AgentModel
	_model.agent = _agent
	add_child(_model)
