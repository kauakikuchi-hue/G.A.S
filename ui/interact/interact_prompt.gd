class_name InteractPrompt
extends CanvasLayer
## O botão preso ao objeto: a tecla, o nome e, se houver, uma linha menor. Clicar ou tocar
## nele vale como apertar a tecla.

signal tapped

## Altura boa para o dedo.
const HEIGHT: float = 52.0
const PAD: float = 12.0
const CAP: float = 32.0
const TAIL: float = 9.0
const LIFT: float = 10.0
const TITLE_SIZE: int = 23
const NOTE_SIZE: int = 16
## Distância mínima da beirada da tela.
const EDGE: float = 14.0

var _spot: InteractSpot
var _pad: bool = false
var _chip: Button = Button.new()
## Até onde vai a ponta que desce para o objeto, no chão do botão.
var _tip: float = 0.0
var _pop: Tween


func _ready() -> void:
	name = "InteractPrompt"
	layer = 2
	add_to_group(ShopScreen.HUD)
	_chip.focus_mode = Control.FOCUS_NONE
	_chip.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_chip.visible = false
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_chip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_chip.pressed.connect(tapped.emit)
	_chip.draw.connect(_paint)
	add_child(_chip)


func _input(event: InputEvent) -> void:
	KeyBinds.notice(event)


func _process(_delta: float) -> void:
	_place()


## Prende o botão a este objeto; nulo guarda.
func show_for(spot: InteractSpot, pad: bool = false) -> void:
	_pad = pad
	_spot = spot
	_place()
	if spot == null:
		return
	if _pop:
		_pop.kill()
	_chip.scale = Vector2.ONE * 0.8
	_chip.modulate.a = 0.0
	_pop = create_tween().set_parallel()
	_pop.tween_property(_chip, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	_pop.tween_property(_chip, "modulate:a", 1.0, 0.08)


func is_showing() -> bool:
	return visible and _chip.visible


func text() -> String:
	if not is_instance_valid(_spot):
		return ""
	var parts: PackedStringArray = [_key(), _spot.title, _note()]
	return " ".join(Array(parts).filter(func(part: String) -> bool: return not part.is_empty()))


## O botão na tela, para clicar nele de verdade.
func rect() -> Rect2:
	return _chip.get_global_rect()


func _place() -> void:
	_chip.visible = is_instance_valid(_spot)
	if not _chip.visible:
		return
	var wide: float = (
		PAD * 2.0
		+ _cap_width()
		+ 10.0
		+ maxf(MenuStyle.wide(_spot.title, TITLE_SIZE), MenuStyle.wide(_note(), NOTE_SIZE))
	)
	_chip.size = Vector2(ceilf(wide), HEIGHT)
	_chip.pivot_offset = Vector2(_chip.size.x * 0.5, HEIGHT)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var at: Vector2 = screen * 0.5
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera:
		at = camera.unproject_position(_spot.prompt_point())
	var corner: Vector2 = at - Vector2(_chip.size.x * 0.5, HEIGHT + TAIL + LIFT)
	var limit: Vector2 = screen - _chip.size - Vector2.ONE * EDGE
	_chip.position = corner.clamp(Vector2.ONE * EDGE, limit.max(Vector2.ONE * EDGE)).round()
	_tip = clampf(at.x - _chip.position.x, TAIL * 2.0, _chip.size.x - TAIL * 2.0)
	_chip.queue_redraw()


## A tecla em uso; no toque, vazia.
func _key() -> String:
	if KeyBinds.on_touch and not _pad:
		return ""
	return KeyBinds.short(Interactor.ACTION, _pad or KeyBinds.on_pad)


## A linha menor. O motivo de não dar para usar vem no lugar dela.
func _note() -> String:
	return _spot.note if _spot.refusal.is_empty() else _spot.refusal


func _cap_width() -> float:
	return KeyCap.width(_key(), CAP, TITLE_SIZE)


func _paint() -> void:
	if not is_instance_valid(_spot):
		return
	var held: bool = _chip.button_pressed
	var fill: Color = MenuStyle.PURPLE if held else MenuStyle.PAPER
	var edge: Color = MenuStyle.LILAC if _chip.is_hovered() else Color(MenuStyle.INK, 0.75)
	var box: Rect2 = Rect2(Vector2.ZERO, _chip.size)
	MenuStyle.chip_box(edge, 2, fill).draw(_chip.get_canvas_item(), box)
	var foot: float = box.end.y - 2.0
	var tail: PackedVector2Array = [
		Vector2(_tip - TAIL, foot), Vector2(_tip, foot + TAIL + 2.0), Vector2(_tip + TAIL, foot)
	]
	_chip.draw_colored_polygon(tail, fill)
	_chip.draw_polyline(tail, edge, 2.0, true)
	var middle: float = HEIGHT * 0.5
	var cap: Rect2 = Rect2(PAD, middle - CAP * 0.5, _cap_width(), CAP)
	KeyCap.paint(_chip, cap, _key(), TITLE_SIZE)
	var left: float = cap.end.x + 10.0
	var title_at: float = middle + TITLE_SIZE * 0.36
	var refused: bool = not _spot.refusal.is_empty()
	if not _note().is_empty():
		title_at = middle - 1.0
		_chip.draw_string(
			MenuStyle.HEAVY,
			Vector2(left, middle + NOTE_SIZE + 1.0),
			_note(),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			NOTE_SIZE,
			MenuStyle.INK if held or refused else MenuStyle.DIM
		)
	_chip.draw_string(
		MenuStyle.HEAVY,
		Vector2(left, title_at),
		_spot.title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		TITLE_SIZE,
		MenuStyle.DIM if refused else MenuStyle.INK
	)
