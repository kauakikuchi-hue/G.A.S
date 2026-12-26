class_name GraveSheet
extends CanvasLayer
## A folha ao lado do Memorial: as fichas dos últimos que não voltaram, da mais nova à mais velha.
## Aparece quando alguém chega perto. Quem foi para o Memorial está em branco; o resto, apagado.

const PAD: Vector2 = Vector2(18.0, 13.0)
const HEAD: String = "NÃO VOLTARAM"
const HEAD_SIZE: int = 23
const LINE_SIZE: int = 19
const LINE: float = 27.0
## Do canto do quadro até a folha, e até a beirada da tela, em pixels.
const GAP: float = 16.0
const EDGE: float = 14.0
## O canto do quadro em que ela encosta, do meio dele.
const CORNER: Vector3 = Vector3(0.95, 0.75, 0.0)
const FADE: float = 0.14

var _board: Node3D
var _lines: Array[Dictionary] = []
var _panel: Control = Control.new()
var _open: bool = false
var _fold: Tween


func setup(board: Node3D) -> GraveSheet:
	_board = board
	return self


func _ready() -> void:
	name = "Sheet"
	layer = 2
	add_to_group(ShopScreen.HUD)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_panel.draw.connect(_paint)
	add_child(_panel)


func _process(_delta: float) -> void:
	if _panel.modulate.a > 0.0:
		_place()


## As últimas fichas, uma por linha.
func write(graves: Array[Dictionary]) -> void:
	_lines = graves.slice(-Casualties.DATA.board_lines)
	_lines.reverse()
	var wide: float = MenuStyle.wide(HEAD, HEAD_SIZE)
	for text: String in texts():
		wide = maxf(wide, MenuStyle.wide(text, LINE_SIZE))
	var tall: float = HEAD_SIZE + LINE * _lines.size() + 6.0
	_panel.size = (Vector2(wide, tall) + PAD * 2.0).ceil()
	_panel.queue_redraw()


func texts() -> PackedStringArray:
	var found: PackedStringArray = []
	for grave: Dictionary in _lines:
		found.append(Casualties.line(grave))
	return found


func is_open() -> bool:
	return _open


## Só abre se há o que ler.
func open(on: bool) -> void:
	var wanted: bool = on and not _lines.is_empty()
	if wanted == _open:
		return
	_open = wanted
	if _fold:
		_fold.kill()
	_place()
	_fold = create_tween()
	_fold.tween_property(_panel, "modulate:a", 1.0 if wanted else 0.0, FADE)


func _place() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_board):
		return
	var at: Vector2 = camera.unproject_position(_board.to_global(CORNER)) + Vector2(GAP, 0.0)
	var limit: Vector2 = get_viewport().get_visible_rect().size - _panel.size
	limit = (limit - Vector2.ONE * EDGE).max(Vector2.ONE * EDGE)
	_panel.position = at.clamp(Vector2.ONE * EDGE, limit).round()


func _paint() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, _panel.size)
	var edge: Color = Color(MenuStyle.INK, 0.75)
	MenuStyle.chip_box(edge, 2, MenuStyle.PAPER).draw(_panel.get_canvas_item(), box)
	var at: Vector2 = PAD + Vector2(0.0, HEAD_SIZE * 0.86)
	_write(HEAD, at, HEAD_SIZE, MenuStyle.INK)
	at.y += 6.0
	var said: PackedStringArray = texts()
	for i: int in said.size():
		at.y += LINE
		_write(said[i], at, LINE_SIZE, MenuStyle.INK if _lines[i]["honored"] else MenuStyle.DIM)


func _write(text: String, at: Vector2, tall: int, ink: Color) -> void:
	_panel.draw_string(MenuStyle.HEAVY, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, ink)
