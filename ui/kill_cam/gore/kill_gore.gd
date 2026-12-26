class_name KillGore
extends Node3D
## Sangue, ossos e entranhas da kill cam. A gota estica na direção do voo e, ao cair, vira mancha
## que se espalha; ossos e órgãos voam pelo palco e a tripa cai como corda.

const PIECES: PackedScene = preload("res://ui/kill_cam/gore/ossos.glb")
const SHEET: Texture2D = preload("res://ui/kill_cam/gore/sangue.png")
const BLOOD: Shader = preload("res://ui/kill_cam/gore/blood.gdshader")
const LENS: Shader = preload("res://ui/kill_cam/gore/blood_lens.gdshader")
const FLESH: Shader = preload("res://ui/kill_cam/gore/flesh.gdshader")

const SKULL: String = "cranio"
const RIBS: String = "costelas"
const FEMUR: String = "femur"
const SPINE: String = "coluna"
const HEART: String = "coracao"
const MEAT: String = "carne"
const IVORY: Color = Color(0.95, 0.9, 0.76)
const PINK: Color = Color(0.9, 0.42, 0.44)
const RAW: Color = Color(0.62, 0.08, 0.1)
const MIST: Color = Color(0.6, 0.02, 0.05, 0.45)
## Quem é comprido voa deitado; e a que altura cada peça repousa.
const LYING: Array[String] = [FEMUR, SPINE]
const REST: Dictionary[String, float] = {
	SKULL: 0.2, RIBS: 0.17, FEMUR: 0.05, SPINE: 0.045, HEART: 0.07, MEAT: 0.045
}

## Desenhos da folha: manchas de 0 a 7, gotas de 8 a 11, golfadas de 12 a 15.
const SPLATS: int = 8
const STREAKS: int = 8
const GUSHES: int = 12
const SPREAD_FRAMES: float = 9.0
const GUSH_FRAMES: float = 13.0
const LENS_FRAMES: int = 95
const MAX_STAINS: int = 90
const FLOOR: float = 0.006
## Onde a lente se suja, para nunca tapar o corpo: posição e tamanho, em frações da altura.
const LENS_SPOTS: Array[Vector3] = [
	Vector3(0.12, 0.2, 0.36), Vector3(0.88, 0.5, 0.46), Vector3(0.72, 0.12, 0.26)
]

var _stage: KillStage
var _quad: QuadMesh = QuadMesh.new()
var _skin: ShaderMaterial = ShaderMaterial.new()
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _drops: Array[MeshInstance3D] = []
var _speeds: Array[Vector3] = []
## Manchas crescendo e golfadas: nó e idade.
var _stains: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _bursts: Array[MeshInstance3D] = []
var _burst_ages: Array[float] = []
var _guts: Array[KillGuts] = []
var _lenses: Array[ColorRect] = []
var _lens_age: int = 0


func _init(stage: KillStage) -> void:
	_stage = stage
	_dice.seed = 9
	_skin.shader = BLOOD
	_skin.set_shader_parameter("sheet", SHEET)
	_quad.material = _skin
	stage.add_child(self)
	stage.landed.connect(_on_landed)


## Uma peça solta, já com a cor dela. `stain` = quanto sangue ela leva.
static func piece(kind: String, stain: float = 0.45) -> MeshInstance3D:
	var all: Node3D = PIECES.instantiate()
	var found: MeshInstance3D = all.find_child(kind, true, false) as MeshInstance3D
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = found.mesh
	all.free()
	match kind:
		HEART:
			node.material_override = flesh(Color(0.72, 0.1, 0.13), stain, 0.9)
		MEAT:
			node.material_override = flesh(RAW, stain, 0.8)
		_:
			node.material_override = flesh(IVORY, stain, 0.35)
	return node


static func flesh(color: Color, stain: float, gloss: float) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = FLESH
	mat.set_shader_parameter("base", color)
	mat.set_shader_parameter("stain", stain)
	mat.set_shader_parameter("gloss", gloss)
	return mat


## O golpe: golfada, névoa e gotas para todo lado, mais para onde ele foi.
func burst(at: Vector3, power: float, way: Vector3 = Vector3.UP) -> void:
	for i: int in 3:
		_add_burst(at + _any() * 0.12 * power, 0.85 * power * _dice.randf_range(0.8, 1.2))
	_stage.cloud(at, int(5 * power), MIST)
	for i: int in int(34.0 * power):
		var dir: Vector3 = (way * 1.1 + _any()).normalized()
		_drop(at + dir * 0.08, dir * _dice.randf_range(0.03, 0.12) * sqrt(power))


## Um esguicho curto, de veia aberta.
func spurt(at: Vector3, way: Vector3, count: int = 6) -> void:
	for i: int in count:
		var dir: Vector3 = (way.normalized() + _any() * 0.28).normalized()
		_drop(at, dir * _dice.randf_range(0.045, 0.085))


## Mancha direto no chão, já no lugar.
func splat(at: Vector3, size: float) -> void:
	if _stains.size() >= MAX_STAINS:
		return
	var node: MeshInstance3D = _sheet_quad(_dice.randi_range(0, SPLATS - 1))
	node.position = Vector3(at.x, FLOOR, at.z)
	node.basis = Basis(Vector3.UP, _dice.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5)
	node.scale = Vector3.ONE * size
	node.set_instance_shader_parameter("edge", 0.97)
	_stains.append(node)
	_ages.append(0.0)


## Poça que cresce devagar embaixo do corpo.
func pool(at: Vector3, size: float) -> void:
	splat(at, size)
	_ages[_ages.size() - 1] = -70.0


## Joga uma peça pelo palco; onde ela cai, suja.
func toss(kind: String, at: Vector3, speed: Vector3, stain: float = 0.45) -> Node3D:
	var holder: Node3D = Node3D.new()
	var node: MeshInstance3D = piece(kind, stain)
	if kind in LYING:
		node.rotation.z = PI * 0.5
	holder.add_child(node)
	holder.position = at
	holder.rotation = _any() * 2.0
	holder.set_meta(KillStage.ROUND, REST[kind])
	holder.set_meta(KillStage.SPIN, _any() * 0.16)
	var turn: float = _dice.randf_range(-0.6, 0.6)
	if kind == RIBS:
		turn = 0.5 * signf(speed.x)
	holder.set_meta(KillStage.SETTLE, Vector3(0.0, turn, 0.0))
	holder.set_meta(KillStage.BLEEDS, stain * 0.9)
	_stage.add_child(holder)
	_stage.throw(holder, speed)
	return holder


func guts(at: Vector3, speed: Vector3, links: int = 16) -> KillGuts:
	var rope: KillGuts = KillGuts.make(links, at, speed, flesh(PINK, 0.42, 0.95))
	_stage.add_child(rope)
	_guts.append(rope)
	return rope


## Sangue na lente, nos cantos.
func lens(count: int) -> void:
	for i: int in mini(count, LENS_SPOTS.size()):
		var spot: Vector3 = LENS_SPOTS[i]
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = LENS
		mat.set_shader_parameter("sheet", SHEET)
		mat.set_shader_parameter("cell", float((i * 3 + 1) % SPLATS))
		var cover: ColorRect = ColorRect.new()
		cover.material = mat
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.lens.add_child(cover)
		var tall: float = _stage.lens.size.y
		cover.size = Vector2(spot.z, spot.z * 1.35) * tall
		cover.position = Vector2(spot.x * _stage.lens.size.x, spot.y * tall) - cover.size * 0.5
		_lenses.append(cover)
	_lens_age = 0


func step(eye: Vector3) -> void:
	_fly(eye)
	_spread()
	_open_bursts(eye)
	_run_lens()
	for rope: KillGuts in _guts:
		rope.step()


func _any() -> Vector3:
	return Vector3(_dice.randfn(), _dice.randfn(), _dice.randfn()).normalized()


func _sheet_quad(cell: int) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.set_instance_shader_parameter("cell", float(cell))
	return node


func _drop(at: Vector3, speed: Vector3) -> void:
	var node: MeshInstance3D = _sheet_quad(STREAKS + _dice.randi_range(0, 3))
	node.position = at
	node.set_meta(&"size", _dice.randf_range(0.16, 0.4))
	_drops.append(node)
	_speeds.append(speed)


func _add_burst(at: Vector3, size: float) -> void:
	var node: MeshInstance3D = _sheet_quad(GUSHES + _dice.randi_range(0, 3))
	node.position = at
	node.set_meta(&"size", size)
	node.set_meta(&"turn", _dice.randf() * TAU)
	_bursts.append(node)
	_burst_ages.append(0.0)


## A gota aponta para onde voa, sempre de frente para a câmera.
func _fly(eye: Vector3) -> void:
	for i: int in range(_drops.size() - 1, -1, -1):
		var node: MeshInstance3D = _drops[i]
		_speeds[i].y -= KillStage.GRAVITY
		node.position += _speeds[i]
		var size: float = node.get_meta(&"size")
		if node.position.y <= FLOOR:
			splat(node.position, size * 1.5)
			node.queue_free()
			_drops.remove_at(i)
			_speeds.remove_at(i)
			continue
		var along: Vector3 = _speeds[i].normalized()
		var front: Vector3 = (eye - node.position).normalized()
		var up: Vector3 = front.cross(along).normalized()
		if up.length() < 0.5:
			continue
		var stretch: float = 0.75 + _speeds[i].length() * 11.0
		node.basis = Basis(along * size * stretch, up * size, along.cross(up) * size)


func _spread() -> void:
	for i: int in _stains.size():
		_ages[i] += 1.0
		if _ages[i] > SPREAD_FRAMES:
			continue
		var t: float = clampf(_ages[i] / SPREAD_FRAMES, 0.0, 1.0)
		if _ages[i] < 0.0:
			# Poça: abre devagar.
			t = 1.0 - _ages[i] / -70.0
			_stains[i].set_instance_shader_parameter("edge", lerpf(0.95, 0.5, sqrt(t)))
			if _ages[i] == -1.0:
				_ages[i] = SPREAD_FRAMES
			continue
		_stains[i].set_instance_shader_parameter("edge", lerpf(0.97, 0.5, sqrt(t)))


## A golfada abre e se rasga em fios.
func _open_bursts(eye: Vector3) -> void:
	for i: int in range(_bursts.size() - 1, -1, -1):
		_burst_ages[i] += 1.0
		var node: MeshInstance3D = _bursts[i]
		var t: float = _burst_ages[i] / GUSH_FRAMES
		if t >= 1.0:
			node.queue_free()
			_bursts.remove_at(i)
			_burst_ages.remove_at(i)
			continue
		var size: float = node.get_meta(&"size")
		var turn: Basis = Basis(Vector3.BACK, node.get_meta(&"turn"))
		var look: Basis = Basis.looking_at(node.position - eye)
		node.basis = (look * turn).scaled_local(Vector3.ONE * size * lerpf(0.35, 1.25, sqrt(t)))
		node.set_instance_shader_parameter("edge", lerpf(0.5, 0.99, t * t))


func _run_lens() -> void:
	if _lenses.is_empty():
		return
	_lens_age += 1
	var open: float = clampf(_lens_age / 5.0, 0.0, 1.0)
	var gone: float = smoothstep(LENS_FRAMES - 35.0, LENS_FRAMES, _lens_age)
	for i: int in _lenses.size():
		var mat: ShaderMaterial = _lenses[i].material as ShaderMaterial
		var edge: float = lerpf(0.95, 0.5, open) + 0.5 * gone
		mat.set_shader_parameter("edge", edge)
		mat.set_shader_parameter("drip", 0.3 * smoothstep(4.0, LENS_FRAMES, _lens_age - i * 3))
	if _lens_age >= LENS_FRAMES:
		for cover: ColorRect in _lenses:
			cover.queue_free()
		_lenses.clear()


func _on_landed(bit: Node3D) -> void:
	var size: float = bit.get_meta(KillStage.BLEEDS, 0.0)
	if size > 0.05:
		splat(bit.position, size)
