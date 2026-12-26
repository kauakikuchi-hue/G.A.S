class_name FxDrift
extends MeshInstance3D
## Uma peça solta de efeito que voa, freia, cresce e some se rasgando. Só desenho.

## Parte da vida em que a peça continua inteira.
const WHOLE: float = 0.35
const GROWN: float = 0.3

var _velocity: Vector3 = Vector3.ZERO
var _drag: float = 0.0
var _seconds: float = 0.4
var _age: float = 0.0
var _size: Vector3 = Vector3.ONE


static func throw(
	parent: Node,
	look: Shader,
	color: Color,
	from: Vector3,
	velocity: Vector3,
	size: Vector3,
	seconds: float,
	drag: float = 3.0
) -> FxDrift:
	var piece: FxDrift = FxDrift.new()
	piece.mesh = FxArt.quad()
	piece.material_override = FxArt.ink(look)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FxArt.paint(piece, color)
	FxArt.vary(piece)
	piece._velocity = velocity
	piece._size = size
	piece._seconds = seconds
	piece._drag = drag
	parent.add_child(piece)
	piece.global_position = from
	piece._show(0.0)
	return piece


func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		queue_free()
		return
	global_position += _velocity * delta
	_velocity *= exp(-_drag * delta)
	_show(_age / _seconds)


func _show(t: float) -> void:
	scale = _size * lerpf(0.45, 1.0, smoothstep(0.0, GROWN, t))
	FxArt.erode(self, inverse_lerp(WHOLE, 1.0, t))
