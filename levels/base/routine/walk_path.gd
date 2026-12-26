class_name WalkPath
extends RefCounted
## Um caminho já com as curvas arredondadas, medido em metros.

const STEP: float = 0.1
## Metade da janela que arredonda as curvas, em passos.
const ROUND: int = 5

var length: float = 0.0

var _points: PackedVector3Array = []
var _far: PackedFloat32Array = []


## `sway`: quanto o caminho serpenteia, em metros, para quem bebeu demais.
func _init(corners: PackedVector3Array, sway: float = 0.0) -> void:
	var fine: PackedVector3Array = _split(corners)
	var last: int = fine.size() - 1
	for i: int in fine.size():
		# A janela encolhe nas pontas: o caminho sai e chega no lugar certo.
		var half: int = mini(ROUND, mini(i, last - i))
		var sum: Vector3 = Vector3.ZERO
		for k: int in range(i - half, i + half + 1):
			sum += fine[k]
		_points.append(sum / (half * 2 + 1))
	if sway > 0.0:
		_wind(sway)
	_far.append(0.0)
	for i: int in range(1, _points.size()):
		length += _points[i].distance_to(_points[i - 1])
		_far.append(length)


func at(far: float) -> Vector3:
	var i: int = _index(far)
	if i >= _points.size() - 1:
		return _points[_points.size() - 1]
	var part: float = (far - _far[i]) / maxf(_far[i + 1] - _far[i], 0.0001)
	return _points[i].lerp(_points[i + 1], clampf(part, 0.0, 1.0))


## Para onde se olha neste ponto do caminho, como giro em volta de Y.
func yaw_at(far: float) -> float:
	var way: Vector3 = at(far + 0.18) - at(far - 0.12)
	if way.length_squared() < 0.0001:
		way = at(length) - at(length - 0.3)
	return RoutineRole.yaw_to(way)


func _index(far: float) -> int:
	return clampi(_far.bsearch(far) - 1, 0, _points.size() - 1)


func _split(corners: PackedVector3Array) -> PackedVector3Array:
	var fine: PackedVector3Array = [corners[0]]
	for i: int in range(1, corners.size()):
		var from: Vector3 = corners[i - 1]
		var count: int = maxi(ceili(from.distance_to(corners[i]) / STEP), 1)
		for k: int in range(1, count + 1):
			fine.append(from.lerp(corners[i], k / float(count)))
	return fine


func _wind(sway: float) -> void:
	var straight: PackedVector3Array = _points.duplicate()
	var last: int = _points.size() - 1
	for i: int in range(1, last):
		var way: Vector3 = (straight[i + 1] - straight[i - 1]).normalized()
		var side: Vector3 = Vector3(way.z, 0.0, -way.x)
		var ends: float = minf(minf(i, last - i) / 8.0, 1.0)
		var far: float = i * STEP
		_points[i] += side * sway * ends * (sin(far * 2.9) * 0.7 + sin(far * 1.7 + 1.0) * 0.3)
