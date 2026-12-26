class_name InkStamp
extends Control
## Um carimbo batido: moldura e palavra, com a tinta falhada. `slam` bate na hora.

const WORN: Texture2D = preload("res://ui/paper/carimbo.png")
const INK: Shader = preload("res://ui/paper/ink_stamp.gdshader")
const TILT: float = -0.2
const SLAM_SECONDS: float = 0.13

var text: String = ""
var color: Color = MenuStyle.LILAC
var font_size: int = 50


func setup(new_text: String, new_color: Color, new_size: int) -> InkStamp:
	text = new_text
	color = new_color
	font_size = new_size
	size = Vector2(MenuStyle.wide(text, font_size) + font_size * 0.56, font_size * 1.3)
	pivot_offset = size * 0.5
	rotation = TILT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = INK
	paint.set_shader_parameter("worn", WORN)
	paint.set_shader_parameter("spread", font_size * 4.0)
	paint.set_shader_parameter("shift", Vector2(text.length() * 0.37, font_size * 0.013))
	material = paint
	queue_redraw()
	return self


## Põe o meio do carimbo neste ponto do pai.
func center_on(point: Vector2) -> InkStamp:
	position = point - size * 0.5
	return self


## A borracha desce no papel.
func slam() -> void:
	visible = true
	scale = Vector2.ONE * 2.1
	modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	(
		tween
		. tween_property(self, "scale", Vector2.ONE, SLAM_SECONDS)
		. set_ease(Tween.EASE_IN)
		. set_trans(Tween.TRANS_QUAD)
	)
	tween.tween_property(self, "modulate:a", 1.0, SLAM_SECONDS * 0.6)


func _draw() -> void:
	var frame: StyleBoxFlat = MenuStyle.chip_box(color, maxi(font_size / 10, 3), Color.TRANSPARENT)
	frame.set_corner_radius_all(maxi(font_size / 7, 4))
	frame.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	draw_string(
		MenuStyle.HEAVY,
		Vector2(0.0, size.y * 0.5 + font_size * 0.36),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		size.x,
		font_size,
		color
	)
