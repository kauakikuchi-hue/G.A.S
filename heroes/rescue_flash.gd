class_name RescueFlash
extends CanvasLayer
## O instante do salvamento do Quickstep: tudo para, sem cor, com a câmera travada.

const FRAMES: int = 34
const SHADER: Shader = preload("res://heroes/rescue_flash.gdshader")

var _left: int = FRAMES
var _mat: ShaderMaterial = ShaderMaterial.new()


static func play(from: Node) -> void:
	var flash: RescueFlash = RescueFlash.new()
	from.get_tree().root.add_child(flash)


func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mat.shader = SHADER
	var cover: ColorRect = ColorRect.new()
	cover.material = _mat
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	get_tree().paused = true


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left == 0:
		get_tree().paused = false
	if _left <= 0:
		_mat.set_shader_parameter("amount", clampf(1.0 + _left / 12.0, 0.0, 1.0))
	if _left <= -12:
		queue_free()
