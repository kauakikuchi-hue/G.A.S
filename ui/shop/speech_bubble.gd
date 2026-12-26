class_name SpeechBubble
extends PanelContainer
## A fala do barman: papel claro em cima da cabeça dele, com um bico apontado para ela.

const PAD: Vector2 = Vector2(20.0, 11.0)
const LINE: float = 4.0
const BEAK: float = 26.0
## Quanto o balão cresce antes de quebrar a frase, e a distância da borda da tela.
const WIDE: float = 330.0
const EDGE: float = 16.0
const FONT_SIZE: int = 26

var _label: Label
## A ponta do bico, contada do canto do balão.
var _tip: Vector2 = Vector2.ZERO


func setup(label: Label) -> void:
	_label = label
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", MenuStyle.DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# O balão já nasce do tamanho da frase inteira; só as letras chegam aos poucos.
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(label)
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = MenuStyle.INK
	paper.border_color = MenuStyle.OUTLINE
	paper.set_border_width_all(int(LINE))
	paper.set_corner_radius_all(14)
	paper.content_margin_left = PAD.x
	paper.content_margin_right = PAD.x
	paper.content_margin_top = PAD.y
	paper.content_margin_bottom = PAD.y
	add_theme_stylebox_override("panel", paper)


## O tamanho da fala nova; frase comprida quebra em duas linhas.
func fit() -> void:
	var room: float = WIDE - PAD.x * 2.0
	var breaks: bool = MenuStyle.wide(_label.text, FONT_SIZE) > room
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if breaks else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = room if breaks else 0.0
	reset_size()


## Fica em cima deste ponto do mundo, com o bico nele, sem sair da tela.
func point_at(mouth: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var at: Vector2 = camera.unproject_position(mouth)
	var corner: Vector2 = at - Vector2(size.x * 0.5, size.y + BEAK)
	position = corner.max(Vector2.ONE * EDGE)
	_tip = Vector2(clampf(at.x - position.x, 34.0, size.x - 34.0), size.y + BEAK)
	pivot_offset = _tip
	queue_redraw()


func _draw() -> void:
	var foot: float = size.y - LINE
	var beak: PackedVector2Array = [
		Vector2(_tip.x - 18.0, foot), _tip, Vector2(_tip.x + 12.0, foot)
	]
	draw_colored_polygon(beak, MenuStyle.OUTLINE)
	var inside: PackedVector2Array = [
		Vector2(_tip.x - 13.0, foot - 1.0),
		_tip - Vector2(0.5, 8.0),
		Vector2(_tip.x + 7.5, foot - 1.0),
	]
	draw_colored_polygon(inside, MenuStyle.INK)
