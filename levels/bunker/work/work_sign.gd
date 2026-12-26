class_name WorkSign
extends Node3D
## A placa em cima de um objeto de trabalho: o número de quem sabe fazer e um anel que fecha
## conforme o trabalho anda. Some enquanto o botão de usar está no lugar dela.

const SHADER: Shader = preload("res://levels/bunker/work/work_sign.gdshader")
const WIDE: float = 0.84
## Vão entre o alto do objeto e a placa.
const LIFT: float = 0.76

static var _paint: ShaderMaterial

## O grupo da HUD apaga este nó quando uma tela abre; o dono da placa só mexe no de dentro.
var _board: Node3D = Node3D.new()
var _disc: MeshInstance3D = MeshInstance3D.new()


static func make(number: int) -> WorkSign:
	var plate: WorkSign = WorkSign.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * WIDE
	plate._disc.mesh = quad
	plate._disc.material_override = _material()
	plate._disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate._disc.set_instance_shader_parameter(&"gear", float(number == 0))
	plate._board.add_child(plate._disc)
	plate.add_child(plate._board)
	if number > 0:
		var digit: Label3D = Label3D.new()
		digit.text = str(number)
		digit.font = MenuStyle.HEAVY
		digit.font_size = 96
		digit.pixel_size = 0.0052
		digit.outline_size = 0
		digit.modulate = GasFx.TECH
		digit.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		digit.no_depth_test = true
		digit.render_priority = _paint.render_priority + 1
		plate._board.add_child(digit)
	return plate


func _ready() -> void:
	add_to_group(ShopScreen.HUD)


func set_shown(on: bool) -> void:
	_board.visible = on


func is_shown() -> bool:
	return _board.visible


func show_part(done: float) -> void:
	_disc.set_instance_shader_parameter(&"done", clampf(done, 0.0, 1.0))


static func _material() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		_paint.render_priority = 2
		_paint.set_shader_parameter("color", GasFx.TECH)
	return _paint
