class_name PaperCard
extends Button
## Uma ficha impressa: a ilustração ocupa tudo e o texto mora na faixa escura de baixo. Escolhida,
## levanta e clareia; aceita, leva o carimbo.

const EDGE: Texture2D = preload("res://ui/paper/folha.jpg")
const SIZE: Vector2 = Vector2(276.0, 414.0)
## A borda de papel em volta da impressão.
const RIM: float = 5.0
const PAD: float = 20.0
const LIGHT: Color = Color(0.93, 0.92, 0.95)
const FADED: Color = Color(0.68, 0.66, 0.72)
const HEAD_SIZE: int = 16
const TITLE_SIZE: int = 32
const EFFECT_SIZE: int = 19
const GAIN_SIZE: int = 26
const TITLE_LINE: float = 278.0
const EFFECT_TOP: float = 291.0
const LIFT: float = 14.0
## Nenhuma ficha fica reta na mesa.
const TILTS: Array[float] = [-0.016, 0.011, -0.007, 0.018]
const SHAKE: Array[float] = [9.0, -7.0, 4.0, 0.0]
## Quanto cada ficha clareia: recusada, à espera e escolhida.
const DIM: float = 0.38
const IDLE: float = 0.8

var paper: Paper
var is_chosen: bool = false:
	set(value):
		if value != is_chosen:
			is_chosen = value
			z_index = int(value)
			_lift()

var _tilt: float = 0.0
var _up: float = 0.0:
	set(value):
		_up = value
		queue_redraw()
var _push: float = 0.0:
	set(value):
		_push = value
		queue_redraw()
var _stamp: InkStamp


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var open: bool = paper.refusal.is_empty()
	var at: Vector2 = Vector2(_push, -LIFT * _up)
	# A sombra cresce quando a ficha sai da mesa.
	var fall: float = 5.0 + 10.0 * _up
	draw_rect(Rect2(Vector2(_push + fall * 0.6, fall), SIZE), Color(0, 0, 0, 0.5))
	var light: float = DIM
	if open:
		light = lerpf(0.86 if is_hovered() else IDLE, 1.0, _up)
	var tone: Color = Color(light, light, light)
	draw_texture_rect(EDGE, Rect2(at, SIZE), false, tone * Color(0.9, 0.88, 0.92))
	draw_set_transform(at)
	var print_box: Rect2 = Rect2(Vector2.ZERO, SIZE).grow(-RIM)
	draw_rect(print_box, Color(0.059, 0.051, 0.067) * tone)
	var art: Texture2D = paper.picture()
	if art:
		draw_texture_rect_region(art, print_box, _crop(art, print_box.size), tone)
	# A faixa separa o título do desenho; na escolhida, a tinta roxa passa por cima.
	var band: Rect2 = Rect2(-10.0, TITLE_LINE - 31.0, SIZE.x + 22.0, 42.0)
	draw_texture_rect(MenuStyle.STROKE, band, false, MenuStyle.OUTLINE)
	if _up > 0.0:
		band.size.x *= _up
		draw_texture_rect(MenuStyle.STROKE, band, false, MenuStyle.PURPLE)
	_line(paper.title, TITLE_LINE, TITLE_SIZE, LIGHT * tone)
	draw_multiline_string(
		MenuStyle.TEXT,
		Vector2(PAD, EFFECT_TOP + MenuStyle.TEXT.get_ascent(EFFECT_SIZE)),
		paper.effect,
		HORIZONTAL_ALIGNMENT_CENTER,
		SIZE.x - PAD * 2.0,
		EFFECT_SIZE,
		3,
		LIGHT * tone
	)
	var foot: float = SIZE.y - 20.0
	if not open:
		_line(paper.refusal, foot, GAIN_SIZE, MenuStyle.RED)
	elif paper.gain:
		_line(paper.gain, foot, GAIN_SIZE, LIGHT * tone)
	else:
		_line(paper.head, foot, HEAD_SIZE, FADED * tone)
	draw_set_transform(Vector2.ZERO)


func setup(new_paper: Paper, index: int) -> PaperCard:
	paper = new_paper
	_tilt = TILTS[index % TILTS.size()]
	size = SIZE
	pivot_offset = SIZE * 0.5
	rotation = _tilt
	return self


## Bate o carimbo em cima da ilustração.
func approve() -> void:
	var tall: int = MenuStyle.fit(paper.stamp, 54, SIZE.x - 50.0)
	_stamp = InkStamp.new().setup(paper.stamp, paper.ink, tall)
	_stamp.center_on(Vector2(SIZE.x * 0.5, 150.0 - LIFT))
	add_child(_stamp)
	_stamp.slam()


func shake() -> void:
	var tween: Tween = create_tween()
	for push: float in SHAKE:
		tween.tween_property(self, "_push", push, 0.04)


## O pedaço da figura que enche a ficha sem esticar.
static func _crop(art: Texture2D, box: Vector2) -> Rect2:
	var whole: Vector2 = art.get_size()
	var part: Vector2 = box * minf(whole.x / box.x, whole.y / box.y)
	return Rect2(Vector2((whole.x - part.x) * 0.5, 0.0), part)


func _lift() -> void:
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(self, "_up", float(is_chosen), 0.12)
	tween.tween_property(self, "rotation", 0.0 if is_chosen else _tilt, 0.12)


func _line(text: String, y: float, font_size: int, color: Color) -> void:
	if text.is_empty():
		return
	var room: float = SIZE.x - PAD * 1.4
	draw_string(
		MenuStyle.HEAVY,
		Vector2(PAD * 0.7, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		room,
		MenuStyle.fit(text, font_size, room),
		color
	)
