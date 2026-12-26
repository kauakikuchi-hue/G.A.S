class_name FxSprite
extends MeshInstance3D
## Impacto ou poeira virado para a câmera: cresce num estalo e some se rasgando.

const POP: float = 0.25

var _seconds: float = 0.2
var _age: float = 0.0
var _size: float = 1.0
var _turn: Basis = Basis.IDENTITY


static func pop(
	parent: Node, look: Shader, point: Vector3, color: Color, size: float, seconds: float
) -> FxSprite:
	var sprite: FxSprite = FxSprite.new()
	sprite.mesh = FxArt.quad()
	sprite.material_override = FxArt.ink(look)
	FxArt.paint(sprite, color)
	FxArt.vary(sprite)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite._seconds = seconds
	sprite._size = size
	parent.add_child(sprite)
	sprite.global_position = point
	sprite._face_camera()
	sprite._show(0.0)
	return sprite


func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		queue_free()
		return
	_show(_age / _seconds)


func _face_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var facing: Basis = camera.global_basis if camera else Basis.IDENTITY
	_turn = facing.orthonormalized() * Basis(Vector3.BACK, FxArt.dice.randf() * TAU)


func _show(t: float) -> void:
	var grown: float = lerpf(0.55, 1.0, minf(t / POP, 1.0))
	global_basis = _turn * Basis.from_scale(Vector3.ONE * _size * grown)
	FxArt.erode(self, inverse_lerp(POP, 1.0, t))
