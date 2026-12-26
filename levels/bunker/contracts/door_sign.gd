class_name DoorSign
extends Node3D
## A plaquinha da porta: diz o que a sala do outro lado paga, ou que está trancada. Fica na verga do
## batente; com a parede cortada, em pé na beirada da folha.

enum Kind { NONE, MONEY, HEAL, GAS, LOCK }

const SHADER: Shader = preload("res://levels/bunker/contracts/door_sign.gdshader")
const PLATE: ShaderMaterial = preload("res://levels/bunker/surface/aco_sala.tres")
const WIDE: float = 0.78
const DEEP: float = 0.1
## Deitada um pouco para trás, para a câmera de cima ler.
const TILT: float = -0.3
const COLORS: Dictionary[Kind, Color] = {
	Kind.NONE: GasFx.NEUTRAL,
	Kind.MONEY: Coin.COLOR,
	Kind.HEAL: GasFx.TECH,
	Kind.GAS: Color(0.66, 0.18, 1.0),
	Kind.LOCK: Color(0.95, 0.12, 0.18),
}

static var _paint: ShaderMaterial

var kind: Kind = Kind.NONE

## A última coisa mostrada: apagada, a placa ainda deixa ver o desenho morto.
var _last: Kind = Kind.NONE
var _face: MeshInstance3D = MeshInstance3D.new()
var _dollar: Label3D = Label3D.new()


func _init() -> void:
	visible = false
	var plate: BoxMesh = BoxMesh.new()
	plate.size = Vector3(WIDE + 0.1, WIDE + 0.1, DEEP)
	plate.material = PLATE
	var back: MeshInstance3D = MeshInstance3D.new()
	back.mesh = plate
	add_child(back)
	var glass: QuadMesh = QuadMesh.new()
	glass.size = Vector2.ONE * WIDE
	_face.mesh = glass
	_face.material_override = _material()
	_face.position.z = DEEP * 0.5 + 0.005
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_face)
	_dollar.text = "$"
	_dollar.font = MenuStyle.HEAVY
	_dollar.font_size = 128
	_dollar.pixel_size = 0.0046
	_dollar.outline_size = 0
	_dollar.position.z = _face.position.z + 0.01
	add_child(_dollar)
	rotation.x = TILT


static func color_of(what: Kind) -> Color:
	return COLORS[what]


func show_kind(what: Kind) -> void:
	kind = what
	if what != Kind.NONE:
		_last = what
	var tint: Color = COLORS[_last]
	_face.set_instance_shader_parameter(&"tint", tint)
	_face.set_instance_shader_parameter(&"kind", float(_last))
	_face.set_instance_shader_parameter(&"power", float(is_lit()))
	_dollar.visible = _last == Kind.MONEY
	_dollar.modulate = tint if is_lit() else Color(tint * 0.13, 1.0)


func is_lit() -> bool:
	return kind != Kind.NONE


## `beam` é a altura da verga (0 = sem batente à vista) e `leaf` a da folha (0 = porta aberta).
func settle(beam: float, leaf: float, depth: float) -> void:
	var framed: bool = beam > leaf
	visible = _last != Kind.NONE if framed else is_lit() and leaf > 0.0
	position = Vector3(0.0, maxf(beam, leaf) + WIDE * 0.46, depth)


static func _material() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	return _paint
