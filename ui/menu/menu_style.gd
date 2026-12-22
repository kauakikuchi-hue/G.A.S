class_name MenuStyle
extends RefCounted
## O jeito dos menus: cartaz escuro de clube, letra clara e o item escolhido em latão.

const PAPER: Color = Color(0.07, 0.06, 0.08, 0.94)
const INK: Color = Color(0.95, 0.93, 0.87)
const DIM: Color = Color(0.62, 0.6, 0.57)
const BRASS: Color = Color(0.93, 0.7, 0.33)
const DARK: Color = Color(0.12, 0.09, 0.06)


static func theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = 26
	theme.set_stylebox("panel", "PanelContainer", _box(PAPER, 34.0, 30.0))
	var flat: StyleBoxFlat = _box(Color(1, 1, 1, 0.0), 18.0, 9.0)
	var lit: StyleBoxFlat = _box(BRASS, 18.0, 9.0)
	for kind: String in ["Button", "LineEdit"]:
		theme.set_stylebox("normal", kind, flat)
		theme.set_stylebox("disabled", kind, flat)
		theme.set_stylebox("pressed", kind, lit)
		theme.set_stylebox("hover", kind, _box(Color(BRASS, 0.18), 18.0, 9.0))
		theme.set_color("font_color", kind, INK)
	theme.set_stylebox("focus", "Button", lit)
	theme.set_stylebox("normal", "LineEdit", _box(Color(1, 1, 1, 0.07), 18.0, 9.0))
	theme.set_stylebox("focus", "LineEdit", _box(Color(BRASS, 0.25), 18.0, 9.0))
	for state: String in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", DARK)
	theme.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	theme.set_color("font_placeholder_color", "LineEdit", Color(DIM, 0.7))
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("separation", "VBoxContainer", 6)
	return theme


static func _box(color: Color, side: float, top: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	return box
