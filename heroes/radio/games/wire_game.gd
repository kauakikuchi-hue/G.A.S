class_name WireGame
extends RadioGame
## Fios: leva cada ponta até o símbolo igual. O último fio se liga sozinho.

const COUNT: int = 4
const TOP: float = 78.0
const GAP: float = 50.0

## Que símbolo está em cada linha, à esquerda e à direita.
var left: Array[int] = []
var right: Array[int] = []
## Linha da ponta solta, à direita, e quantos já foram ligados.
var row: int = 0
var done: int = 0


func _init() -> void:
	title = "FIOS"
	hint = "ligue os iguais"
	keys = [[UP, DOWN], [PRESS]]
	limit = 360


func _deal(rng: RandomNumberGenerator) -> void:
	left = shuffled(rng, COUNT)
	right = shuffled(rng, COUNT)
	done = 0
	row = 0


func _play(pilot: Pilot) -> int:
	var turn: int = int(pilot.just_pressed(DOWN)) - int(pilot.just_pressed(UP))
	if turn != 0:
		_move(turn)
	if not pilot.just_pressed(PRESS):
		return RUNNING
	if right[row] != left[done]:
		return MISS
	done += 1
	if done >= COUNT - 1:
		return HIT
	_move(1)
	return RUNNING


## Pula as pontas já ligadas.
func _move(turn: int) -> void:
	for i: int in COUNT:
		row = posmod(row + turn, COUNT)
		if left.find(right[row]) >= done:
			return


func paint(on: CanvasItem) -> void:
	for i: int in COUNT:
		var y: float = TOP + GAP * i
		on.draw_rect(Rect2(0.0, y - 7.0, 62.0, 14.0), GREY)
		on.draw_rect(Rect2(392.0, y - 7.0, 68.0, 14.0), GREY)
		_symbol(on, left[i], Vector2(82.0, y), MenuStyle.INK)
		_symbol(on, right[i], Vector2(372.0, y), MenuStyle.INK)
	for i: int in done:
		_wire(on, i, Vector2(354.0, TOP + GAP * right.find(left[i])), ICE)
	var end: Vector2 = Vector2(330.0, TOP + GAP * row)
	_wire(on, done, end, MenuStyle.LILAC)
	for up: float in [-1.0, 1.0]:
		on.draw_line(end, end + Vector2(13.0, 8.0 * up), MenuStyle.INK, 4.0, true)


func _wire(on: CanvasItem, from_row: int, to: Vector2, color: Color) -> void:
	var from: Vector2 = Vector2(100.0, TOP + GAP * from_row)
	var line: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var t: float = i / 24.0
		var bend: Vector2 = Vector2(120.0, 0.0)
		line.append(from.bezier_interpolate(from + bend, to - bend, to, t))
	on.draw_polyline(line, MenuStyle.OUTLINE, 17.0, true)
	on.draw_polyline(line, color, 10.0, true)


static func _symbol(on: CanvasItem, kind: int, at: Vector2, color: Color) -> void:
	match kind:
		0:
			on.draw_rect(Rect2(at - Vector2(11.0, 11.0), Vector2(22.0, 22.0)), color)
		1:
			on.draw_circle(at, 12.0, color, true, -1.0, true)
		2:
			var shape: PackedVector2Array = [Vector2(0, -14), Vector2(14, 11), Vector2(-14, 11)]
			on.draw_colored_polygon(Transform2D(0.0, at) * shape, color)
		_:
			for flip: float in [-1.0, 1.0]:
				var arm: Vector2 = Vector2(10.0, 10.0 * flip)
				on.draw_line(at - arm, at + arm, color, 7.0, true)
