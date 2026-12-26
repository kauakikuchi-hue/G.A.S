class_name TrophyNotice
extends CanvasLayer
## Aviso curto de troféu novo: entra pela direita, embaixo do dinheiro, e some sozinho.
## Vários ao mesmo tempo passam um de cada vez.

const TOP: float = 150.0
const TALL: float = 60.0
const PAD: float = 14.0
const CUP: float = 34.0
const TITLE_SIZE: int = 25
const KIND_SIZE: int = 14
const KIND: String = "TROFÉU"
const SLIDE: float = 0.2
const STAY: float = 2.6
const BRASS: Color = Color(0.86, 0.68, 0.44)

var _queue: Array[TrophyData] = []
var _now: TrophyData
var _plate: Control = Control.new()
var _width: float = 0.0
var _move: Tween


func _ready() -> void:
	name = "TrophyNotice"
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.visible = false
	_plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_plate.offset_top = TOP
	_plate.offset_bottom = TOP + TALL
	_plate.draw.connect(_paint)
	add_child(_plate)


func show_all(fresh: Array[TrophyData]) -> void:
	_queue.append_array(fresh)
	if _now == null:
		_next()


## O que está na tela agora; vazio se não há aviso.
func text() -> String:
	return _now.title if _now else ""


## Onde a placa está na tela.
func box() -> Rect2:
	return _plate.get_global_rect()


## Passa para o próximo aviso, ou some.
func skip() -> void:
	_next()


func _next() -> void:
	if _move:
		_move.kill()
	_now = _queue.pop_front() if _queue else null
	_plate.visible = _now != null
	if _now == null:
		return
	_width = PAD * 3.0 + CUP + _wide(_now.title)
	_slide_to(0.0)
	_plate.queue_redraw()
	Sfx.once(self, &"fanfare", -16.0)
	_move = create_tween()
	_move.tween_method(_slide_to, 0.0, 1.0, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	_move.tween_interval(STAY)
	_move.tween_method(_slide_to, 1.0, 0.0, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_IN
	)
	_move.tween_callback(_next)


## De 0 (fora da tela) a 1 (encostado na beirada).
func _slide_to(amount: float) -> void:
	_plate.offset_left = -_width * amount
	_plate.offset_right = _plate.offset_left + _width


func _wide(line: String) -> float:
	return MenuStyle.HEAVY.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x


func _paint() -> void:
	if _now == null:
		return
	var box: Rect2 = Rect2(Vector2.ZERO, _plate.size)
	MenuStyle.chip_box(Color(MenuStyle.INK, 0.16)).draw(_plate.get_canvas_item(), box)
	_plate.draw_rect(Rect2(0.0, 0.0, 4.0, TALL), BRASS)
	_paint_cup(Vector2(PAD + CUP * 0.5, TALL * 0.5))
	var left: float = PAD * 2.0 + CUP
	_line(KIND, Vector2(left, 22.0), KIND_SIZE, MenuStyle.DIM)
	_line(_now.title, Vector2(left, 47.0), TITLE_SIZE, MenuStyle.INK)


func _line(line: String, at: Vector2, font_size: int, color: Color) -> void:
	_plate.draw_string(MenuStyle.HEAVY, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Taça simples: boca larga, duas alças, haste e base.
func _paint_cup(at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		_plate.draw_arc(at + Vector2(side * 9.5, -6.5), 5.5, 0.0, TAU, 20, BRASS, 2.5, true)
	var bowl: PackedVector2Array = [
		Vector2(-10.5, -14.5),
		Vector2(10.5, -14.5),
		Vector2(9.0, -3.0),
		Vector2(3.0, 4.0),
		Vector2(-3.0, 4.0),
		Vector2(-9.0, -3.0),
	]
	for i: int in bowl.size():
		bowl[i] += at
	_plate.draw_colored_polygon(bowl, BRASS)
	_plate.draw_rect(Rect2(at + Vector2(-2.0, 3.0), Vector2(4.0, 7.0)), BRASS)
	_plate.draw_rect(Rect2(at + Vector2(-8.0, 10.0), Vector2(16.0, 4.5)), BRASS)
