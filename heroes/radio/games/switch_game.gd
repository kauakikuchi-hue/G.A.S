class_name SwitchGame
extends RadioGame
## Telefonista: a central dos heróis pergunta o motivo, e a ordem do menu muda toda vez. O número
## escolhe direto; com o direcional, escolhe e confirma.

const LINES: Array[String] = [
	"Mutante gigante", "Gato na árvore", "Autógrafo", "Assalto a banco", "Reclamação"
]
const RIGHT_ONE: int = 0

var menu: Array[int] = []
var at: int = 0


func _init() -> void:
	title = "TELEFONISTA"
	hint = "qual a emergência?"
	keys = [[&"member_1", &"member_2", &"member_3", &"member_4", &"member_5"]]
	limit = 240


func _deal(rng: RandomNumberGenerator) -> void:
	menu = shuffled(rng, LINES.size())
	at = 0


func _play(pilot: Pilot) -> int:
	for i: int in menu.size():
		if pilot.just_pressed(StringName("member_%d" % (i + 1))):
			at = i
			return _say(i)
	at = posmod(at + int(pilot.just_pressed(DOWN)) - int(pilot.just_pressed(UP)), menu.size())
	return _say(at) if pilot.just_pressed(PRESS) else RUNNING


func _say(index: int) -> int:
	return HIT if menu[index] == RIGHT_ONE else MISS


func paint(on: CanvasItem) -> void:
	for i: int in menu.size():
		var y: float = 82.0 + i * 41.0
		if i == at:
			var box: Rect2 = Rect2(10.0, y - 27.0, 390.0, 38.0)
			on.draw_style_box(MenuStyle.chip_box(PICK, 0, PICK), box)
		write(on, Vector2(26.0, y), str(i + 1), 25, MenuStyle.INK)
		var ink: Color = MenuStyle.INK if i == at else MenuStyle.DIM
		write(on, Vector2(66.0, y), LINES[menu[i]], 22, ink)
