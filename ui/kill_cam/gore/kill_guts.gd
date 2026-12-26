class_name KillGuts
extends MeshInstance3D
## Uma tripa de verdade: corda com peso, que se amontoa no chão e pode ficar presa no corpo de
## onde saiu. A malha é refeita a cada quadro em volta dela.

const SIDES: int = 8
## Anéis entre um ponto e o seguinte.
const SMOOTH: int = 3
const RADIUS: float = 0.04
const LINK: float = 0.066
const FLOOR: float = 0.03
const PASSES: int = 7
## A tripa nunca fica esticada: quanto ela dobra em cada ponto e de quantos em quantos vira.
const CURL: float = 0.5
const CURL_PACE: float = 0.62
const CURL_PULL: float = 0.3
const DRAG: float = 0.985
## Quanto do deslize sobra a cada quadro encostado no chão.
const GRIP: float = 0.55

var _spots: PackedVector3Array = PackedVector3Array()
var _before: PackedVector3Array = PackedVector3Array()
var _holder: Node3D
var _pin: Vector3 = Vector3.ZERO
var _order: PackedInt32Array = PackedInt32Array()


## `links` pedaços saindo deste ponto. A ponta solta vai na frente; a outra fica no corpo.
static func make(links: int, at: Vector3, speed: Vector3, skin: Material) -> KillGuts:
	var guts: KillGuts = KillGuts.new()
	guts.mesh = ArrayMesh.new()
	guts.material_override = skin
	for i: int in links:
		var share: float = float(i) / (links - 1)
		var curl: Vector3 = Vector3(cos(i * 1.9), sin(i * 2.3), sin(i * 1.3)) * 0.035
		guts._spots.append(at + curl)
		guts._before.append(at + curl - speed * lerpf(0.15, 1.0, share) + curl * 0.12)
	return guts


## Prende a primeira ponta neste corpo, num ponto dele.
func hang_on(holder: Node3D, pin: Vector3) -> void:
	_holder = holder
	_pin = pin


## Solta do corpo; cai onde estiver.
func let_go() -> void:
	_holder = null


func step() -> void:
	for i: int in _spots.size():
		var speed: Vector3 = (_spots[i] - _before[i]) * DRAG
		_before[i] = _spots[i]
		_spots[i] += speed + Vector3.DOWN * KillStage.GRAVITY
	_curl_up()
	_push_apart()
	for pass_index: int in PASSES:
		if is_instance_valid(_holder):
			_spots[0] = _holder.global_transform * _pin
		for i: int in _spots.size() - 1:
			var gap: Vector3 = _spots[i + 1] - _spots[i]
			var fix: Vector3 = gap * (0.5 * (1.0 - LINK / maxf(gap.length(), 0.001)))
			_spots[i] += fix
			_spots[i + 1] -= fix
	for i: int in _spots.size():
		if _spots[i].y < FLOOR + RADIUS:
			_spots[i].y = FLOOR + RADIUS
			_before[i] = _spots[i].lerp(_before[i], GRIP)
	_draw()


func lowest() -> float:
	var low: float = INF
	for spot: Vector3 in _spots:
		low = minf(low, spot.y)
	return low


## Cada ponto foge do meio dos vizinhos, ora para um lado, ora para o outro.
func _curl_up() -> void:
	for i: int in range(1, _spots.size() - 1):
		var along: Vector3 = _spots[i + 1] - _spots[i - 1]
		var across: Vector3 = Vector3.UP if absf(along.y) < along.length() * 0.8 else Vector3.BACK
		var side: Vector3 = along.cross(across).normalized()
		var bend: Vector3 = side * sin(i * CURL_PACE) * CURL * LINK
		_spots[i] = _spots[i].lerp((_spots[i - 1] + _spots[i + 1]) * 0.5 + bend, CURL_PULL)


## Uma volta não atravessa a outra: é o que faz o monte.
func _push_apart() -> void:
	var room: float = RADIUS * 1.9
	for i: int in _spots.size():
		for k: int in range(i + 2, _spots.size()):
			var gap: Vector3 = _spots[k] - _spots[i]
			var far: float = gap.length()
			if far >= room:
				continue
			var way: Vector3 = gap / far if far > 0.0001 else Vector3.UP
			var push: Vector3 = way * (room - far) * 0.5
			_spots[i] -= push
			_spots[k] += push


func _draw() -> void:
	var rings: int = (_spots.size() - 1) * SMOOTH + 1
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var side: Vector3 = Vector3.RIGHT
	for ring: int in rings:
		var here: Vector3 = _along(float(ring) / SMOOTH)
		var ahead: Vector3 = _along(float(ring + 1) / SMOOTH) - _along(float(ring - 1) / SMOOTH)
		ahead = ahead.normalized() if ahead.length() > 0.0001 else Vector3.UP
		side = (side - ahead * side.dot(ahead)).normalized()
		if side.length() < 0.5:
			side = ahead.cross(Vector3.FORWARD).normalized()
		var up: Vector3 = ahead.cross(side)
		# Gomos, e as pontas fechadas.
		var wide: float = RADIUS * (1.0 + 0.2 * sin(ring * 1.35) + 0.08 * sin(ring * 0.47))
		wide *= clampf(minf(ring, rings - 1 - ring) * 0.7, 0.05, 1.0)
		for k: int in SIDES:
			var angle: float = TAU * k / SIDES
			var out: Vector3 = side * cos(angle) + up * sin(angle)
			points.append(here + out * wide)
			normals.append(out)
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = _weave(rings)
	var skin: ArrayMesh = mesh as ArrayMesh
	skin.clear_surfaces()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)


## A curva passa por todos os pontos.
func _along(t: float) -> Vector3:
	var last: int = _spots.size() - 1
	var i: int = clampi(floori(t), 0, last - 1)
	var before: Vector3 = _spots[maxi(i - 1, 0)]
	var after: Vector3 = _spots[mini(i + 2, last)]
	return _spots[i].cubic_interpolate(_spots[i + 1], before, after, clampf(t - i, 0.0, 1.0))


func _weave(rings: int) -> PackedInt32Array:
	if not _order.is_empty():
		return _order
	for ring: int in rings - 1:
		for k: int in SIDES:
			var a: int = ring * SIDES + k
			var b: int = ring * SIDES + (k + 1) % SIDES
			_order.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	return _order
