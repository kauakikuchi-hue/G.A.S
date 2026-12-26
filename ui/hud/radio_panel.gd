class_name RadioPanel
extends HudCard
## O rádio na tela. Com ele na mão, mostra o jogo da vez; para o resto da equipe fica só a tarja com
## o herói e a contagem. As medidas são as do desenho aprovado (docs/mecanicas/radio_minigames.png).

const SKIN: Texture2D = preload("res://ui/paper/bancada.jpg")
## O desenho foi feito para uma tela de 1920; a do jogo tem 1152.
const SCALE: float = 0.6
const BODY: Vector2 = Vector2(494.0, 458.0)
const STRIP: Vector2 = Vector2(330.0, 84.0)
const CORNER: float = 18.0
const SIDE: float = 20.0
const LINE: float = 474.0
const SCREEN: Rect2 = Rect2(18.0, 126.0, 458.0, 272.0)
const CAP: float = 27.0
const CAP_LETTER: int = 17
const GROOVE: Color = Color(0.1, 0.092, 0.11)
const STEEL: Color = Color(0.42, 0.41, 0.46)
const EDGE_LIT: Color = Color(0.23, 0.22, 0.26)
const GLASS: Color = Color(0.022, 0.024, 0.032)
const LATE: Color = Color(1.0, 0.36, 0.4)

var radio: HeroRadio

var _last_game: RadioGame
var _skin_of_body: PackedVector2Array


func _ready() -> void:
	super()
	_skin_of_body = _rounded(Rect2(Vector2.ZERO, BODY), CORNER)


func _process(_delta: float) -> void:
	visible = radio != null and radio.state == HeroRadio.State.WAITING
	if not visible:
		_last_game = null
		return
	if radio.game:
		_last_game = radio.game
	queue_redraw()


## Se esta tela mostra o jogo, e não só a contagem.
func is_open() -> bool:
	return visible and radio.is_playing(squad.party.viewed())


## O texto que sobe quando uma rodada acaba; vazio fora disso.
func change_text() -> String:
	if radio.result_left <= 0 or radio.result == 0:
		return ""
	var side: String = "-" if radio.result < 0 else "+"
	return "%s %d s" % [side, absi(radio.result) / Engine.physics_ticks_per_second]


func _draw() -> void:
	if radio == null or radio.data == null or squad == null:
		return
	var tall: Vector2 = BODY if is_open() else STRIP
	draw_set_transform(size - tall * SCALE, 0.0, Vector2.ONE * SCALE)
	if is_open():
		_draw_body()
		_draw_head(66.0, 101.0)
		_draw_game()
		_draw_keys()
	else:
		draw_style_box(_box(MenuStyle.PAPER, MenuStyle.OUTLINE, 12), Rect2(Vector2.ZERO, STRIP))
		_draw_head(36.0, 66.0, STRIP.x - SIDE)
	_draw_change()


func _draw_body() -> void:
	draw_rect(Rect2(441.0, -92.0, 9.0, 96.0), MenuStyle.OUTLINE)
	draw_rect(Rect2(442.5, -90.0, 6.0, 94.0), STEEL)
	draw_rect(Rect2(442.5, -90.0, 2.0, 94.0), STEEL.lightened(0.3))
	draw_style_box(
		_box(GROOVE.lightened(0.05), MenuStyle.OUTLINE, 8), Rect2(44.0, -22.0, 68.0, 30.0)
	)
	var back: Rect2 = Rect2(Vector2.ZERO, BODY)
	draw_style_box(_box(MenuStyle.OUTLINE, MenuStyle.OUTLINE, int(CORNER) + 3), back.grow(3.0))
	var spots: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in _skin_of_body:
		spots.append(point / BODY.x)
	draw_colored_polygon(_skin_of_body, Color(0.62, 0.6, 0.66), spots, SKIN)
	draw_polyline(_skin_of_body + PackedVector2Array([_skin_of_body[0]]), EDGE_LIT, 2.0, true)


## O herói, a contagem e a barra do tempo que falta.
func _draw_head(name_line: float, bar_line: float, right: float = LINE) -> void:
	var hero: String = radio.data.display_name.to_upper()
	HudDraw.text(self, Vector2(SIDE, name_line), hero, 27, MenuStyle.INK)
	var under: Vector2 = Vector2(SIDE, name_line + 22.0)
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	draw_string(MenuStyle.TEXT, under, "a caminho", left, -1, 17, MenuStyle.DIM)
	var count: String = str(radio.seconds())
	var tall: int = 66 if right == LINE else 46
	var edge: float = right - 18.0
	var at: Vector2 = Vector2(edge - MenuStyle.wide(count, tall), name_line + 21.0)
	HudDraw.text(self, at, count, tall, MenuStyle.INK)
	HudDraw.text(self, Vector2(edge + 6.0, at.y), "s", 20, MenuStyle.DIM)
	var bar: Rect2 = Rect2(SIDE, bar_line, right - SIDE, 9.0)
	draw_rect(bar, GROOVE)
	bar.size.x *= clampf(float(radio.left) / radio.total, 0.0, 1.0)
	draw_rect(bar, MenuStyle.INK)


func _draw_game() -> void:
	draw_style_box(_box(GLASS, EDGE_LIT.darkened(0.35), 10, 3), SCREEN)
	if _last_game == null:
		return
	HudDraw.text(self, SCREEN.position + Vector2(20.0, 33.0), _last_game.title, 24, MenuStyle.INK)
	var room: float = SCREEN.size.x - 20.0
	var right: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT
	var at: Vector2 = SCREEN.position + Vector2(0.0, 31.0)
	draw_string(MenuStyle.TEXT, at, _last_game.hint, right, room, 17, MenuStyle.DIM)
	var from: Vector2 = size - BODY * SCALE + (SCREEN.position + Vector2(3.0, 0.0)) * SCALE
	# O jogo cabe por dentro da moldura.
	var inner: float = (SCREEN.size.x - 6.0) / RadioGame.SCREEN.x
	draw_set_transform(from, 0.0, Vector2(inner, 1.0) * SCALE)
	_last_game.paint(self)
	draw_set_transform(size - BODY * SCALE, 0.0, Vector2.ONE * SCALE)
	# O tempo da rodada, colado na borda de baixo da tela.
	var line: Rect2 = Rect2(SCREEN.position + Vector2(10.0, SCREEN.size.y - 7.0), Vector2(0.0, 3.0))
	line.size.x = (SCREEN.size.x - 20.0) * clampf(_last_game.time_left(), 0.0, 1.0)
	draw_rect(line, MenuStyle.DIM)


func _draw_keys() -> void:
	var x: float = SIDE
	if _last_game:
		for group: Array in _last_game.keys:
			for action: StringName in group:
				x = _key(x, action) + 8.0
			x += 17.0
	var word: String = "Largar"
	var edge: float = LINE - MenuStyle.TEXT.get_string_size(word, 0, -1, 20).x
	draw_string(MenuStyle.TEXT, Vector2(edge, 436.0), word, 0, -1, 20, MenuStyle.INK)
	var wide: float = KeyCap.width(KeyBinds.short(&"ability"), CAP, CAP_LETTER)
	_key(edge - wide - 8.0, &"ability")


## Desenha a tecla e devolve onde ela acaba.
func _key(x: float, action: StringName) -> float:
	var word: String = KeyBinds.short(action)
	var box: Rect2 = Rect2(x, 415.0, KeyCap.width(word, CAP, CAP_LETTER), CAP)
	KeyCap.paint(self, box, word, CAP_LETTER)
	return box.end.x


func _draw_change() -> void:
	var line: String = change_text()
	if line.is_empty():
		return
	var gone: float = 1.0 - float(radio.result_left) / RadioData.load_data().result_frames
	var color: Color = GasFx.TECH if radio.result < 0 else LATE
	var at: Vector2 = Vector2(34.0, -34.0 - 16.0 * ease(gone, 0.3))
	MenuStyle.write(self, at, line, 46, Color(color, minf((1.0 - gone) * 3.0, 1.0)))


static func _box(fill: Color, edge: Color, corner: int, width: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = MenuStyle.chip_box(edge, width, fill)
	box.set_corner_radius_all(corner)
	return box


static func _rounded(box: Rect2, radius: float) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	var middles: Array[Vector2] = [
		Vector2(box.end.x - radius, box.position.y + radius),
		box.end - Vector2.ONE * radius,
		Vector2(box.position.x + radius, box.end.y - radius),
		box.position + Vector2.ONE * radius,
	]
	for i: int in 4:
		for step: int in 7:
			var angle: float = -PI * 0.5 + PI * 0.5 * (i + step / 6.0)
			line.append(middles[i] + Vector2.from_angle(angle) * radius)
	return line
