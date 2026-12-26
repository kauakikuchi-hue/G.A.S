class_name RangeTarget
extends StaticBody3D
## Alvo do estande: deita com um tiro e levanta sozinho. Pode correr de um lado para o outro.

signal fell

const DOWN_FRAMES: int = 100
## Radianos por quadro: cai mais depressa do que levanta.
const FALL: float = 0.24
const RISE: float = 0.09
const FLAT: float = -1.45

## Metros para cada lado, e quadros de uma ida e volta. Zero fica parado.
@export var swing: float = 0.0
@export var period: int = 300

var _down: int = 0
var _frame: int = 0

@onready var _home: float = position.x
@onready var _life: Damageable = $Damageable
@onready var _board: Node3D = $Board


func _ready() -> void:
	_life.damaged.connect(_drop.unbind(3))


func is_up() -> bool:
	return _down == 0


func _physics_process(_delta: float) -> void:
	if swing > 0.0:
		_frame += 1
		position.x = _home + sin(_frame * TAU / period) * swing
	if _down > 0:
		_down -= 1
		if is_up():
			_show_up(true)
	var goal: float = 0.0 if is_up() else FLAT
	_board.rotation.x = move_toward(_board.rotation.x, goal, RISE if is_up() else FALL)


func _drop() -> void:
	if not is_up():
		return
	_down = DOWN_FRAMES
	_show_up(false)
	Sfx.once(self, &"base_target", -9.0)
	fell.emit()


## Deitado, nem a bala nem a mira o encontram.
func _show_up(up: bool) -> void:
	collision_layer = 2 if up else 0
	_life.hidden = not up
