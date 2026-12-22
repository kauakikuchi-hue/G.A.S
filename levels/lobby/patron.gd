class_name Patron
extends Node3D
## Cliente do clube: agente do GAS de uniforme e número, fazendo uma coisa só.

enum Activity { TALK, DRINK, SMOKE, PIANO, BASS, DRUMS, SAX, BARTEND }

## Mesmo andamento de tools/make_jazz.py.
const BEATS_PER_SECOND: float = 126.0 / 60.0
const BODY: Vector3 = Vector3(0.8, 0.9, 0.8)
const WOOD: Color = Color(0.36, 0.19, 0.1)
const BRASS: Color = Color(0.72, 0.55, 0.25)
const BLACK: Color = Color(0.11, 0.11, 0.13)

@export var tag: String = "1F"
@export var activity: Activity = Activity.TALK
## Sentado num banco, em vez de em pé.
@export var seated: bool = true

var _phase: float = 0.0
var _cheer_left: float = 0.0
var _rest_y: float = 0.0
var _body: Node3D = Node3D.new()
var _prop: Node3D = Node3D.new()


func _ready() -> void:
	_phase = float(tag.hash() % 1000) / 100.0
	add_child(_body)
	_rest_y = 0.4 if seated else 0.0
	_body.position.y = _rest_y
	if seated:
		_box(self, Vector3(0.55, 0.4, 0.55), Vector3(0, 0.2, 0), WOOD)
	_box(_body, BODY, Vector3(0, 0.45, 0), BLACK)
	_box(_body, Vector3(0.5, 0.18, 0.08), Vector3(0, 0.6, -0.42), Color(0.75, 0.78, 0.8))
	_paint_number()
	_body.add_child(_prop)
	_build_prop()
	_block()


## Pula de alegria por alguns segundos.
func cheer(seconds: float) -> void:
	_cheer_left = seconds


func _process(delta: float) -> void:
	_cheer_left = maxf(_cheer_left - delta, 0.0)
	var t: float = Time.get_ticks_msec() / 1000.0
	var beat: float = absf(sin(PI * t * BEATS_PER_SECOND))
	var hop: float = absf(sin(t * 9.0 + _phase)) * 0.35 * minf(_cheer_left, 1.0)
	_body.position.y = _rest_y + hop
	match activity:
		Activity.TALK:
			# Fala em turnos: gesticula um tempo, depois só escuta.
			var talking: float = clampf(sin(t * 0.9 + _phase) * 3.0, 0.0, 1.0)
			_body.rotation.z = sin(t * 7.0 + _phase) * 0.06 * talking
			_body.scale.y = 1.0 + sin(t * 11.0 + _phase) * 0.04 * talking
		Activity.DRINK:
			var sip: float = smoothstep(0.75, 1.0, sin(t * 0.8 + _phase))
			_prop.position = Vector3(0.3, 0.3, -0.55).lerp(Vector3(0.05, 0.52, -0.6), sip)
			_prop.rotation.x = sip * 0.9
			_body.rotation.x = sip * 0.12
		Activity.SMOKE:
			_body.rotation.x = sin(t * 0.7 + _phase) * 0.05
		Activity.BARTEND:
			_prop.position.x = sin(t * 3.0) * 0.18
			_body.rotation.z = sin(t * 3.0) * 0.04
		_:
			_body.scale.y = 1.0 - 0.07 * beat
			_body.rotation.z = sin(PI * t * BEATS_PER_SECOND) * 0.06


## Número nos quatro lados, para se ler de qualquer ângulo.
func _paint_number() -> void:
	for i: int in 4:
		var label: Label3D = Label3D.new()
		label.text = tag
		label.font_size = 64
		label.pixel_size = 0.005
		label.outline_size = 0
		label.modulate = Color(0.85, 0.85, 0.82)
		var side: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.5)
		label.position = side * 0.41 + Vector3.UP * (0.28 if i == 0 else 0.5)
		label.rotation.y = i * PI * 0.5 + PI
		_body.add_child(label)


func _build_prop() -> void:
	match activity:
		Activity.DRINK:
			_box(_prop, Vector3(0.16, 0.2, 0.16), Vector3.ZERO, Color(0.85, 0.55, 0.15))
			_box(_prop, Vector3(0.18, 0.06, 0.18), Vector3(0, 0.12, 0), Color(0.95, 0.93, 0.86))
		Activity.SMOKE:
			_prop.position = Vector3(0.14, 0.42, -0.55)
			_box(_prop, Vector3(0.05, 0.05, 0.24), Vector3.ZERO, Color(0.93, 0.92, 0.88))
			_box(_prop, Vector3(0.06, 0.06, 0.05), Vector3(0, 0, -0.13), Color(1.0, 0.5, 0.15))
			_prop.add_child(_smoke())
		Activity.BARTEND:
			_prop.position = Vector3(0, 0.62, -0.6)
			_box(_prop, Vector3(0.3, 0.06, 0.2), Vector3.ZERO, Color(0.9, 0.9, 0.88))
		Activity.PIANO:
			_box(self, Vector3(1.6, 1.1, 0.6), Vector3(0, 0.55, -1.05), Color(0.2, 0.1, 0.07))
			_box(self, Vector3(1.5, 0.08, 0.3), Vector3(0, 0.72, -0.65), Color(0.93, 0.92, 0.88))
		Activity.BASS:
			_prop.position = Vector3(0.1, 0, -0.65)
			_box(_prop, Vector3(0.65, 0.95, 0.25), Vector3(0, 0.5, 0), WOOD)
			_box(_prop, Vector3(0.1, 1.0, 0.1), Vector3(0, 1.4, 0), Color(0.15, 0.08, 0.05))
		Activity.DRUMS:
			_drum(0.42, 0.4, Vector3(0, 0.4, -0.95), Color(0.75, 0.73, 0.68))
			_drum(0.26, 0.2, Vector3(-0.6, 0.65, -0.7), Color(0.75, 0.73, 0.68))
			_drum(0.38, 0.03, Vector3(0.75, 1.1, -0.7), BRASS)
			_drum(0.3, 0.03, Vector3(-0.85, 1.0, -0.45), BRASS)
		Activity.SAX:
			_prop.position = Vector3(0, 0.3, -0.55)
			_box(_prop, Vector3(0.12, 0.6, 0.12), Vector3(0, 0, 0), BRASS)
			_box(_prop, Vector3(0.16, 0.14, 0.34), Vector3(0, -0.28, -0.14), BRASS)
			_box(_prop, Vector3(0.24, 0.24, 0.16), Vector3(0, -0.14, -0.3), BRASS)


## Poucas partículas, que sobem devagar e somem.
func _smoke() -> CPUParticles3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = GasFx.material(Color(0.8, 0.8, 0.78, 0.28))
	var puff: CPUParticles3D = CPUParticles3D.new()
	puff.mesh = mesh
	puff.amount = 6
	puff.lifetime = 2.4
	puff.preprocess = 2.4
	puff.direction = Vector3.UP
	puff.spread = 12.0
	puff.gravity = Vector3.ZERO
	puff.initial_velocity_min = 0.35
	puff.initial_velocity_max = 0.5
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(0.6, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = curve
	puff.position.z = -0.15
	return puff


## Ninguém atravessa um cliente.
func _block() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 1.4, 0.8)
	shape.shape = box
	shape.position.y = 0.7
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(shape)
	add_child(body)


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	_mesh(parent, mesh, pos, color)


func _drum(radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	_mesh(self, mesh, pos, color)


func _mesh(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mat.rim_enabled = color == BLACK
	mat.rim = 0.6
	mat.rim_tint = 0.2
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
