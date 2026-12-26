class_name CodeGame
extends RadioGame
## Código: seis setas na ordem. A primeira errada perde a rodada.

const LENGTH: int = 6
const WAYS: Array[StringName] = [UP, RIGHT, DOWN, LEFT]

var code: Array[int] = []
var at: int = 0


func _init() -> void:
	title = "CÓDIGO"
	hint = "siga as setas"
	keys = [[UP, LEFT, DOWN, RIGHT]]


func _deal(rng: RandomNumberGenerator) -> void:
	at = 0
	code.clear()
	for i: int in LENGTH:
		code.append(rng.randi_range(0, 3))


func _play(pilot: Pilot) -> int:
	for way: int in WAYS.size():
		if not pilot.just_pressed(WAYS[way]):
			continue
		if way != code[at]:
			return MISS
		at += 1
		return HIT if at >= LENGTH else RUNNING
	return RUNNING


func paint(on: CanvasItem) -> void:
	for i: int in code.size():
		var center: Vector2 = Vector2(55.0 + i * 70.0, 150.0)
		if i == at:
			var box: Rect2 = Rect2(center - Vector2(33.0, 39.0), Vector2(66.0, 78.0))
			on.draw_style_box(MenuStyle.chip_box(PICK, 0, PICK), box)
		var color: Color = ICE if i < at else (MenuStyle.INK if i == at else GREY)
		on.draw_colored_polygon(_arrow(center, code[i]), color)


static func _arrow(center: Vector2, way: int) -> PackedVector2Array:
	var shape: PackedVector2Array = [
		Vector2(0, -24),
		Vector2(22, 2),
		Vector2(9, 2),
		Vector2(9, 24),
		Vector2(-9, 24),
		Vector2(-9, 2),
		Vector2(-22, 2),
	]
	return Transform2D(way * PI * 0.5, center) * shape
