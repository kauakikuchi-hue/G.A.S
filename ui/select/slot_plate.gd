class_name SlotPlate
extends Control
## O que está escrito embaixo do retrato: número, função, grau, vida com o que o gás levou, doença,
## pontos guardados, equipamento e os três caminhos.

const CARD: String = "res://ui/shop/cards/%s.png"
const FADED: Shader = preload("res://ui/select/faded.gdshader")
const U: float = SelectSlot.UNIT
const WORN: Color = Color(0.48, 0.255, 0.7, 0.9)
const TILES: int = 4
const TILE_GAP: float = 8.0
const TILE_TALL: float = 82.0
const KIT_TOP: float = 116.0
const LEVELS: int = 3
const NUMBER: int = 67
const NAME: int = 20
const LIFE: int = 16
const SMALL: int = 13
const TINY: int = 11
const CHUNKS: int = 10

## Sem a fileira de baixo, para a vaga de canto.
var is_short: bool = false

var _file: RecruitFile
var _letter: String = ""
var _figures: Array[TextureRect] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in TILES:
		var figure: TextureRect = TextureRect.new()
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(figure)
		_figures.append(figure)
	resized.connect(_lay)


func put(file: RecruitFile, letter: String) -> void:
	_file = file
	_letter = letter
	for i: int in TILES:
		var id: StringName = file.gear if i == 0 else file.paths[i - 1].id
		var known: bool = i == 0 or file.levels[i - 1] > 0
		_figures[i].texture = load(CARD % id) if id else null
		_figures[i].material = null
		if not known:
			var shade: ShaderMaterial = ShaderMaterial.new()
			shade.shader = FADED
			_figures[i].material = shade
	_lay()


func _tile(index: int) -> Rect2:
	var wide: float = (size.x - (TILES - 1) * TILE_GAP * U) / TILES
	var left: float = index * (wide + TILE_GAP * U)
	return Rect2(left, KIT_TOP * U, wide, TILE_TALL * U)


func _lay() -> void:
	for i: int in TILES:
		var box: Rect2 = _tile(i)
		var side: float = 56.0 * U
		_figures[i].visible = not is_short
		_figures[i].position = box.position + Vector2((box.size.x - side) * 0.5, 3.0 * U)
		_figures[i].size = Vector2.ONE * side
	queue_redraw()


func _draw() -> void:
	if _file == null:
		return
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var spot: Vector2 = Vector2(0.0, 90.0) * U
	var figure: String = str(_file.number)
	draw_string(MenuStyle.HEAVY, spot, figure, middle, 76.0 * U, NUMBER, MenuStyle.INK)
	var left: float = 78.0 * U
	var room: float = size.x - left
	if _file.points > 0:
		var saved: String = SkillShelf.amount(_file.points, "ponto")
		var wide: float = MenuStyle.wide(saved, SMALL)
		HudDraw.text(self, Vector2(size.x - wide, 25.0 * U), saved, SMALL, MenuStyle.LILAC)
		room -= wide + 8.0 * U
	var name_size: int = MenuStyle.fit(_file.role, NAME, room)
	HudDraw.text(self, Vector2(left, 32.0 * U), _file.role, name_size, MenuStyle.INK)
	var patch: Rect2 = Rect2(Vector2(left, 58.0 * U), Vector2.ONE * 38.0 * U)
	HudDraw.patch(self, patch, _letter, MenuStyle.INK)
	_draw_life(Vector2(128.0, 54.0) * U)
	if not is_short:
		_draw_kit()


func _draw_life(at: Vector2) -> void:
	HudDraw.text(self, at + Vector2(0.0, 18.0 * U), str(_file.life), LIFE, MenuStyle.INK)
	var bar: Rect2 = Rect2(at + Vector2(0.0, 27.0 * U), Vector2(size.x - at.x - 3.0 * U, 17.0 * U))
	HudDraw.bar(self, bar, _file.left, _file.left, CHUNKS, HudDraw.LIFE)
	if _file.disease.is_empty():
		return
	var wide: float = MenuStyle.wide(_file.disease, TINY) + 14.0 * U
	var tag: Rect2 = Rect2(size.x - wide, at.y - 3.0 * U, wide, 25.0 * U)
	var red: StyleBoxFlat = MenuStyle.chip_box(HudDraw.RED, 0, HudDraw.RED)
	red.set_corner_radius_all(2)
	draw_style_box(red, tag)
	var line: Vector2 = tag.position + Vector2(7.0, 19.0) * U
	HudDraw.text(self, line, _file.disease, TINY, MenuStyle.INK)


## O primeiro é o equipamento, de borda roxa; os outros, os caminhos do número.
func _draw_kit() -> void:
	for i: int in TILES:
		var box: Rect2 = _tile(i)
		var worn: bool = i == 0 and _file.gear != &""
		var edge: Color = WORN if worn else _faint(0.2)
		var fill: Color = MenuStyle.DARK if i > 0 or worn else Color.TRANSPARENT
		var frame: StyleBoxFlat = MenuStyle.chip_box(edge, 1, fill)
		frame.set_corner_radius_all(4)
		draw_style_box(frame, box)
		if i > 0:
			_draw_pips(box, _file.levels[i - 1])


func _draw_pips(box: Rect2, level: int) -> void:
	var pip: Vector2 = Vector2((box.size.x - 20.0 * U) / LEVELS, 6.0 * U)
	for i: int in LEVELS:
		var left: float = box.position.x + 6.0 * U + i * (pip.x + 4.0 * U)
		var spot: Rect2 = Rect2(Vector2(left, box.end.y - 15.0 * U), pip)
		draw_rect(spot, MenuStyle.INK if i < level else _faint(0.2))


func _faint(amount: float) -> Color:
	return Color(MenuStyle.INK, amount)
