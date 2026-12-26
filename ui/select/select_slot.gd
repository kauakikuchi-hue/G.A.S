class_name SelectSlot
extends Control
## Uma vaga da seleção: o retrato na parede de altura e a ficha embaixo. Mostra quem escolhe, quem
## já foi, a IA ou a falta de alguém. Só desenha e avisa do dedo e do mouse.

signal turned(way: int)
signal tapped

enum Kind { NONE, PERSON, MACHINE, WAITING }

## O desenho foi medido em 1920x1080; aqui a tela 16:9 tem 1152 de largura.
const UNIT: float = 0.6
const U: float = UNIT
const WALL: Texture2D = preload("res://ui/paper/parede.jpg")
const TAPE: Texture2D = preload("res://ui/select/silhueta.png")
const DOG_TAG: Texture2D = preload("res://ui/select/plaqueta.png")
const WALL_LOOK: Shader = preload("res://ui/select/wall.gdshader")
const SHADE: Shader = preload("res://ui/select/shade.gdshader")
const SIZE: Vector2 = Vector2(344.0, 836.0)
const PAD: float = 24.0
const STRIP: float = 8.0
## Do pé do retrato ao fim da vaga.
const FOOT: float = 252.0
const SHORT_FOOT: float = 146.0
const DARK: Color = Color(0.043, 0.038, 0.05)
const LINE: Color = Color(0.106, 0.094, 0.122, 0.69)
const APTO: Color = Color(0.78, 0.608, 0.949)
const BUSY: Color = Color(0.91, 0.157, 0.239)
const AWAY: Color = Color(0.353, 0.337, 0.38)
## Plaquetas penduradas; daí em diante, o número diz.
const TAGS: int = 3
const TAG_TURNS: Array[float] = [4.0, -7.0, 9.0]
## Faixa do alto e do pé do retrato em que o dedo vale como a seta.
const ARROW_REACH: float = 120.0
## Arrastar mais que isto troca de número; menos, é um toque.
const DRAG: float = 46.0
const NUDGE: float = 9.0

var kind: Kind = Kind.NONE
## Vaga pequena, sem a fileira de equipamento.
var is_short: bool = false

var _color: Color = Color.WHITE
var _label: String = ""
var _call: String = ""
var _file: RecruitFile
var _is_ready: bool = false
var _is_taken: bool = false
var _nudge: Vector2 = Vector2.ZERO
var _grab: Vector2 = Vector2.INF
var _rubber: Panel = Panel.new()
var _strip: ColorRect = ColorRect.new()
var _box: Control = Control.new()
var _wall: ColorRect = ColorRect.new()
var _lines: Control = Control.new()
var _tape: TextureRect = TextureRect.new()
var _figure: AgentFigure = AgentFigure.new()
var _shade: ColorRect = ColorRect.new()
var _over: Control = Control.new()
var _apto: InkStamp = InkStamp.new().setup("APTO", APTO, 54)
var _busy: InkStamp = InkStamp.new().setup("OCUPADO", BUSY, 35)
var _arrows: Control = Control.new()
var _plate: SlotPlate = SlotPlate.new()


## `place` é a coluna, só para a parede não se repetir de uma vaga para a outra.
func setup(place: int) -> SelectSlot:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = WALL_LOOK
	look.set_shader_parameter("wall", WALL)
	look.set_shader_parameter("across", 760.0 * U)
	var from: Vector2 = Vector2(place * 23 % 100, (place * 41 + 10) % 100) / 100.0
	look.set_shader_parameter("shift", from * Vector2(464.0, 208.0) * U)
	_wall.material = look
	return self


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var white: StyleBoxFlat = StyleBoxFlat.new()
	_rubber.add_theme_stylebox_override("panel", white)
	_rubber.scale = Vector2.ONE * U
	MenuStyle.sew(_rubber)
	_box.clip_contents = true
	_tape.texture = TAPE
	_tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tape.modulate.a = 0.92
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var dusk: ShaderMaterial = ShaderMaterial.new()
	dusk.shader = SHADE
	_shade.material = dusk
	_plate.is_short = is_short
	for part: Control in [_rubber, _strip, _box, _arrows, _plate]:
		add_child(part)
	for part: Control in [_wall, _lines, _tape, _figure, _shade, _over, _apto, _busy]:
		_box.add_child(part)
	for part: Control in [_rubber, _strip, _box, _wall, _lines, _tape, _shade, _over, _arrows]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_over.draw.connect(_draw_over)
	_arrows.draw.connect(_draw_arrows)
	resized.connect(_lay)
	_apto.visible = false
	_busy.visible = false
	_lay()


## Uma pessoa parada num número. `way` diz de que lado ele veio.
func person(
	label: String,
	color: Color,
	file: RecruitFile,
	letter: String,
	ready: bool,
	taken: bool,
	way: int
) -> void:
	_dress(Kind.PERSON, label, color)
	_put_file(file, letter, way)
	if ready != _is_ready:
		_is_ready = ready
		_figure.aim(ready)
		_apto.visible = ready
		if ready:
			_apto.slam()
	_mark_taken(taken)
	_repaint()


func machine(file: RecruitFile, letter: String) -> void:
	_dress(Kind.MACHINE, "IA", MenuStyle.DIM.lightened(0.1))
	_clear_stamps()
	_put_file(file, letter, 0)
	_repaint()


## Falta alguém aqui: `call` é o que fazer para entrar.
func waiting(call: String) -> void:
	_dress(Kind.WAITING, "", AWAY)
	_call = call
	_clear_stamps()
	_repaint()


## A recusa: a vaga treme e o carimbo bate de novo.
func refuse() -> void:
	var tween: Tween = _box.create_tween()
	var home: float = PAD * U
	for push: float in [-6.0, 5.0, -3.0, 0.0]:
		tween.tween_property(_box, "position:x", home + push, 0.04)
	if _is_taken:
		_busy.slam()


## A seta deste lado dá um tranco.
func nudge(way: int) -> void:
	_nudge = Vector2(1.0, 0.0) if way < 0 else Vector2(0.0, 1.0)
	var tween: Tween = create_tween()
	tween.tween_method(_push_arrows, _nudge, Vector2.ZERO, 0.18)


func portrait() -> Rect2:
	return Rect2(_box.position, _box.size)


func number() -> int:
	return _file.number if _file and kind in [Kind.PERSON, Kind.MACHINE] else 0


func is_showing_ready() -> bool:
	return _is_ready


func is_showing_taken() -> bool:
	return _is_taken


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
		turned.emit(-1)
	elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		turned.emit(1)
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grab = button.position
		elif _grab != Vector2.INF:
			_let_go(button.position)


## Soltou o dedo: arrastou o retrato, tocou numa seta ou no meio dele.
func _let_go(at: Vector2) -> void:
	var pulled: float = at.y - _grab.y
	var from: float = _grab.y - _box.position.y
	_grab = Vector2.INF
	if absf(pulled) > DRAG * U:
		turned.emit(1 if pulled < 0.0 else -1)
	elif not _is_ready and from < ARROW_REACH * U:
		turned.emit(-1)
	elif not _is_ready and absf(from - _box.size.y) < ARROW_REACH * U:
		turned.emit(1)
	elif from < _box.size.y:
		tapped.emit()


func _dress(new_kind: Kind, label: String, color: Color) -> void:
	if kind != new_kind:
		kind = new_kind
		_figure.rest(kind == Kind.WAITING)
		_lay()
	_label = label
	_color = color


func _put_file(file: RecruitFile, letter: String, way: int) -> void:
	_file = file
	_figure.wear(file.number, way)
	_plate.put(file, letter)


func _mark_taken(taken: bool) -> void:
	if taken == _is_taken:
		return
	_is_taken = taken
	_busy.visible = taken
	if taken:
		_busy.slam()


func _clear_stamps() -> void:
	_is_ready = false
	_figure.aim(false)
	_apto.visible = false
	_mark_taken(false)


func _repaint() -> void:
	_strip.color = Color(_color, 0.6 if kind == Kind.WAITING else 1.0)
	_tape.visible = kind == Kind.WAITING
	_plate.visible = kind != Kind.WAITING
	_plate.modulate.a = 0.36 if _is_taken else 1.0
	_arrows.visible = kind == Kind.PERSON and not _is_ready
	_lines.modulate.a = 0.55 if kind == Kind.WAITING else 1.0
	var dim: bool = _is_taken or kind == Kind.WAITING
	var look: ShaderMaterial = _wall.material as ShaderMaterial
	look.set_shader_parameter("light", 0.42 if dim else 1.12)
	look.set_shader_parameter("contrast", 1.0 if dim else 1.15)
	look.set_shader_parameter("tint", _color)
	look.set_shader_parameter("tint_mix", _tint())
	if _is_taken:
		_figure.paint(0.3, 0.0)
	else:
		_figure.paint(0.9 if kind == Kind.MACHINE else 1.15, float(kind == Kind.MACHINE))
	_lines.queue_redraw()
	_over.queue_redraw()
	_arrows.queue_redraw()


func _tint() -> float:
	# O dono da tela é branco: a parede dele fica como é.
	if kind == Kind.PERSON:
		return 0.85 if _color.s > 0.1 else 0.0
	return 0.45 if kind == Kind.MACHINE else 0.0


func _lay() -> void:
	var foot: float = (SHORT_FOOT if is_short else FOOT) * U
	var inner: float = size.x - PAD * 2.0 * U
	var top: float = (PAD + STRIP) * U
	_rubber.size = size / U
	_strip.position = Vector2(PAD, PAD) * U
	_strip.size = Vector2(inner, STRIP * U + 1.0)
	_box.position = Vector2(PAD * U, top)
	_box.size = Vector2(inner, size.y - top - (PAD * U if kind == Kind.WAITING else foot))
	for part: Control in [_wall, _lines, _shade, _over]:
		part.size = _box.size
	var portrait_tall: float = size.y - top - foot
	_figure.size = Vector2(inner, portrait_tall)
	_plate.position = Vector2(PAD * U, top + portrait_tall + 16.0 * U)
	_plate.size = Vector2(inner, foot - 16.0 * U - PAD * U)
	_arrows.position = _box.position
	_arrows.size = _figure.size
	var tape: Vector2 = Vector2(316.0, 700.0) * U
	var spare: Vector2 = _box.size - Vector2(296.0, 780.0) * U
	_tape.size = tape
	_tape.position = Vector2(-10.0, 42.0) * U + spare * 0.5
	var middle: float = inner * 0.5
	_apto.center_on(Vector2(middle + 4.0 * U, portrait_tall - 83.0 * U))
	_busy.center_on(Vector2(middle - 4.0 * U, portrait_tall * 0.55))
	_lines.queue_redraw()
	_over.queue_redraw()
	_arrows.queue_redraw()


## A régua da parede: um traço com o número, um tracinho nas beiradas, até o pé.
func _draw_lines() -> void:
	var y: float = 66.0
	var mark: int = 120
	var end: float = _box.size.y / U
	while y < end:
		_lines.draw_rect(Rect2(0.0, y * U, _box.size.x, 3.0 * U), LINE)
		if mark > 0:
			var at: Vector2 = Vector2(10.0, y - 7.0) * U
			HudDraw.text(_lines, at, str(mark), 15, Color(LINE, 0.8))
		var half: float = (y + 56.0) * U
		var tick: Vector2 = Vector2(34.0, 3.0) * U
		_lines.draw_rect(Rect2(Vector2(0.0, half), tick), LINE)
		_lines.draw_rect(Rect2(Vector2(_box.size.x - tick.x, half), tick), LINE)
		y += 112.0
		mark -= 20


## O que fica na frente do agente: etiqueta, plaquetas e o aviso de quem falta.
func _draw_over() -> void:
	if kind == Kind.WAITING:
		if _call:
			_draw_call()
		return
	_draw_tags()
	var wide: float = MenuStyle.wide(_label, 16) + 26.0 * U
	_over.draw_rect(Rect2(0.0, 0.0, wide, 40.0 * U), _color)
	HudDraw.text(_over, Vector2(13.0, 28.0) * U, _label, 16, DARK)


func _draw_call() -> void:
	var font_size: int = MenuStyle.fit(_call, 25, _box.size.x - 90.0 * U)
	var pill: Vector2 = Vector2(MenuStyle.wide(_call, font_size) + 60.0 * U, 75.0 * U)
	var at: Vector2 = Vector2((_box.size.x - pill.x) * 0.5, _box.size.y * 0.505 - pill.y * 0.5)
	var under: StyleBoxFlat = MenuStyle.chip_box(Color.TRANSPARENT, 0, Color(0.0, 0.0, 0.0, 0.6))
	under.set_corner_radius_all(roundi(pill.y * 0.5))
	_over.draw_style_box(under, Rect2(at + Vector2(0.0, 5.0 * U), pill))
	var face: StyleBoxFlat = under.duplicate() as StyleBoxFlat
	face.bg_color = MenuStyle.INK
	_over.draw_style_box(face, Rect2(at, pill))
	var line: Vector2 = at + Vector2(30.0 * U, pill.y * 0.5 + font_size * 0.36)
	HudDraw.text(_over, line, _call, font_size, MenuStyle.OUTLINE)


## Uma plaqueta para cada morto com este número; passando de três, o número diz.
func _draw_tags() -> void:
	var shown: int = mini(_file.dead, TAGS)
	var tag: Vector2 = Vector2(40.0, 91.0) * U
	var step: float = 20.0 if _arrows.visible else 26.0
	var shine: float = 0.42 if _is_taken else 1.12
	for i: int in shown:
		var hook: Vector2 = Vector2(_box.size.x - (32.0 + i * step) * U, -9.0 * U)
		var turn: float = deg_to_rad(TAG_TURNS[i])
		_over.draw_set_transform(hook + Vector2(3.0, 5.0) * U, turn)
		var hang: Rect2 = Rect2(Vector2(-tag.x * 0.5, 0.0), tag)
		_over.draw_texture_rect(DOG_TAG, hang, false, Color(0.0, 0.0, 0.0, 0.6))
		_over.draw_set_transform(hook, turn)
		_over.draw_texture_rect(DOG_TAG, hang, false, Color(shine, shine, shine))
	_over.draw_set_transform(Vector2.ZERO)
	if _file.dead > TAGS:
		var line: String = "x%d" % _file.dead
		var at: Vector2 = Vector2(_box.size.x - 12.0 * U - MenuStyle.wide(line, 16), 112.0 * U)
		MenuStyle.write(_over, at, line, 16, MenuStyle.INK)


func _push_arrows(push: Vector2) -> void:
	_nudge = push
	_arrows.queue_redraw()


func _draw_arrows() -> void:
	var up: PackedVector2Array = [
		Vector2(0.5, 0.0),
		Vector2(1.0, 0.72),
		Vector2(1.0, 1.0),
		Vector2(0.5, 0.38),
		Vector2(0.0, 1.0),
		Vector2(0.0, 0.72),
	]
	var middle: float = _arrows.size.x * 0.5
	var high: float = (12.0 - _nudge.x * NUDGE) * U
	var low: float = _arrows.size.y - (64.0 - _nudge.y * NUDGE) * U
	_draw_arrow(up, Vector2(middle, high), 1.0)
	_draw_arrow(up, Vector2(middle, low), -1.0)


func _draw_arrow(shape: PackedVector2Array, top: Vector2, way: float) -> void:
	for layer: Vector2 in [Vector2(3.0, 4.0), Vector2(-2.0, -2.0), Vector2.ZERO]:
		var points: PackedVector2Array = []
		for corner: Vector2 in shape:
			var y: float = corner.y if way > 0.0 else 1.0 - corner.y
			points.append(top + (Vector2((corner.x - 0.5) * 124.0, y * 52.0) + layer) * U)
		_arrows.draw_colored_polygon(points, _color if layer == Vector2.ZERO else DARK)
