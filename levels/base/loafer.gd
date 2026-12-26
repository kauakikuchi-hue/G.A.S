class_name Loafer
extends Patron
## Figurante com pose escolhida à mão, em vez da que vem com a atividade dele.

@export var stance: String = "lean"


func _ready() -> void:
	super()
	rest(stance)
