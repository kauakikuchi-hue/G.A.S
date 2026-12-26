class_name CodePanel
extends WorkObject
## A mesa da saída, com um botão de girar para cada pista. Cada aperto acende mais uma luz daquela
## régua, de 1 a 5 e de volta ao 1. Com as três certas, o elevador abre.

signal solved

const MAX_DIGIT: int = 5
const KIND: WorkKind = preload("res://data/work/senha.tres")
## Onde fica o desenho da pista: na prateleira em cima da régua.
const ICON_AT: Vector3 = Vector3(0.0, 1.62, -0.26)

var code: Array[int] = [1, 1, 1]
var shown: Array[int] = [1, 1, 1]
var dials: Array[InteractSpot] = []
## Falso = a mesa está na sala, mas apagada.
var enabled: bool = false:
	set(value):
		enabled = value
		_refresh()

var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(new_code: Array[int]) -> CodePanel:
	code = new_code
	furnish(KIND)
	Sfx.dress(_sfx, &"click", -4.0)
	add_child(_sfx)
	return self


func stand(room: Node3D, where: WorkPlace) -> void:
	super(room, where)
	for i: int in kind.sections:
		var icon: Node3D = Clue.icon(i as Clue.Kind)
		icon.position = ICON_AT + Vector3.RIGHT * kind.section_at(i)
		prop.add_child(icon)
		var dial: InteractSpot = InteractSpot.new()
		dial.title = kind.title
		dial.for_guests = true
		dial.objects = prop.section_objects(i)
		dial.used.connect(_turn.bind(i).unbind(1))
		add_child(dial)
		dial.global_position = prop.section_spot(i)
		dials.append(dial)
	_refresh()


func is_solved() -> bool:
	return shown == code


func _turn(index: int) -> void:
	shown[index] = shown[index] % MAX_DIGIT + 1
	_sfx.pitch_scale = 0.7 + shown[index] * 0.12
	_sfx.play()
	if is_solved():
		Sfx.once(get_parent(), &"code_ok", -5.0)
		solved.emit()
	_refresh()


## Resolvida, a mesa fica acesa e ninguém mexe mais.
func _refresh() -> void:
	for i: int in dials.size():
		dials[i].enabled = enabled and not is_solved()
		prop.show_section(i, float(shown[i]) / MAX_DIGIT if enabled else 0.0)
