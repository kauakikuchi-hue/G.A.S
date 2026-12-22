class_name GameTitle
extends CanvasLayer
## O nome do jogo sobre o clube, na abertura. Some quando o jogador começa a andar.

const FADE: float = 0.8
const WALK_SPEED: float = 0.5

## Aparece uma vez por abertura do jogo, não a cada volta ao clube.
static var shown: bool = false

var _player: AgentCube
var _box: VBoxContainer = VBoxContainer.new()
var _leaving: bool = false


func setup(player: AgentCube) -> GameTitle:
	_player = player
	return self


func _ready() -> void:
	shown = true
	layer = 4
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_box.offset_top = 90.0
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_line("GAS", 150, MenuStyle.BRASS, 26)
	_line("GRUPAMENTO ANTI-SUPERS", 30, MenuStyle.INK, 10)


func _process(_delta: float) -> void:
	if _leaving or _player.velocity.length() < WALK_SPEED:
		return
	_leaving = true
	var tween: Tween = create_tween()
	tween.tween_property(_box, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)


func _line(text: String, font_size: int, color: Color, outline: int) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", MenuStyle.DARK)
	label.add_theme_constant_override("outline_size", outline)
	_box.add_child(label)
