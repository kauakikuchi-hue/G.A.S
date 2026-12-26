class_name MeteorSky
extends CanvasLayer
## A queda vista de dentro: a tela inteira esquenta, chove brasa e, no impacto, a parede de fogo
## sai do ponto da queda e passa por cima de tudo.

const LOOK: Shader = preload("res://heroes/meteor/meteor_sky.gdshader")
## Quadros da parede de fogo, do clarão parado e da volta da imagem.
const SPREAD: int = 16
const HOLD: int = 12
const CLEAR: int = 84

var heat: float = 0.0

var _mat: ShaderMaterial = ShaderMaterial.new()
var _cover: ColorRect = ColorRect.new()
var _age: int = -1
var _time: float = 0.0


func _ready() -> void:
	layer = 4
	_mat.shader = LOOK
	_mat.set_shader_parameter("smoke", FxNoise.cloud())
	_cover.material = _mat
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)


func is_covering() -> bool:
	return _age >= SPREAD and _age <= SPREAD + HOLD


func strike() -> void:
	_age = 0


## `spot` = onde ele cai, no mundo.
func aim(spot: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var size: Vector2 = _cover.size
	if camera == null or size.y <= 0.0:
		return
	_mat.set_shader_parameter("center", camera.unproject_position(spot) / size)
	_mat.set_shader_parameter("aspect", size.x / size.y)


func _physics_process(delta: float) -> void:
	_time += delta
	_mat.set_shader_parameter("time", _time)
	_mat.set_shader_parameter("heat", heat)
	if _age < 0:
		return
	_age += 1
	_mat.set_shader_parameter("blast", clampf(float(_age) / SPREAD, 0.0, 1.0))
	_mat.set_shader_parameter("ash", clampf(float(_age - SPREAD - HOLD) / CLEAR, 0.0, 1.0))
	if _age > SPREAD + HOLD + CLEAR:
		queue_free()
