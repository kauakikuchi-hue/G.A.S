class_name ModuleLasers
extends Node3D
## Corredor de lasers: feixes que acendem em ritmo em volta das caixas. Só com o 2 na sala o
## ritmo aparece antes; quem o jogador controla e cruza um feixe aceso dispara o alarme. A IA
## anda na fila do 1 e não esbarra. O 2 desliga tudo de fora.

const BEAMS: int = 4
const HALF: float = 2.6
const PERIOD: int = 150
const LIT_FRAMES: int = 80
## Quanto antes o 2 mostra que o feixe vai acender.
const WARN_FRAMES: int = 40
const HOLD: float = 360.0
const REST_FRAMES: int = 420
const VISITORS: int = 3
const WIDTH: float = 0.35
const LIT: Color = Color(1.0, 0.1, 0.08, 0.9)
const SOON: Color = Color(1.0, 0.35, 0.3, 0.28)
const HINT: Color = Color(1.0, 0.2, 0.15, 0.05)

var _director: BunkerDirector
var _cell: Vector2i
var _clock: int = 0
var _rest: int = 0
var _beams: Array[MeshInstance3D] = []
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(director: BunkerDirector, cell: Vector2i) -> void:
	_director = director
	_cell = cell


func _ready() -> void:
	for i: int in BEAMS:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(HALF * 2.0, 0.07, 0.07)
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = mesh
		beam.material_override = GasFx.material(HINT)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation.y = i * TAU / BEAMS
		beam.position = Vector3.BACK.rotated(Vector3.UP, beam.rotation.y) * HALF + Vector3.UP * 0.6
		add_child(beam)
		_beams.append(beam)
		_add_post(Vector3(HALF, 0.0, HALF).rotated(Vector3.UP, beam.rotation.y))
	var station: Station = Station.new().setup(_director.squad, 2, HOLD)
	station.call_distance = Station.ROOM_DISTANCE
	add_child(station)
	station.global_position = _director.map.grid.free_spot(
		global_position, global_position + Shop.SCREEN_DOWN * 4.6
	)
	station.done.connect(_switch_off)
	_sfx.stream = SfxSynth.make_warning()
	_sfx.volume_db = -10.0
	add_child(_sfx)


func _physics_process(_delta: float) -> void:
	_clock += 1
	_rest = maxi(_rest - 1, 0)
	var read: bool = _is_read()
	for i: int in BEAMS:
		var tint: Color = HINT
		if is_lit(i):
			tint = LIT
		elif read and _frames_to_light(i) <= WARN_FRAMES:
			tint = SOON
		(_beams[i].material_override as StandardMaterial3D).albedo_color = tint
	if _rest == 0 and _director.squad.party.people().any(is_crossed):
		_rest = REST_FRAMES
		_sfx.play()
		_director.call_reinforcements(VISITORS)


## Um lado de cada vez, em volta das caixas. Depois do alarme, descansam apagados.
func is_lit(beam: int) -> bool:
	return _rest == 0 and _phase(beam) < LIT_FRAMES


## Se o agente está em cima de um feixe aceso.
func is_crossed(agent: AgentCube) -> bool:
	if agent.is_down() or agent.is_dodging():
		return false
	for i: int in BEAMS:
		var local: Vector3 = _beams[i].to_local(agent.global_position)
		if is_lit(i) and absf(local.x) <= HALF and absf(local.z) <= WIDTH:
			return true
	return false


func _phase(beam: int) -> int:
	return (_clock + beam * PERIOD / BEAMS) % PERIOD


func _frames_to_light(beam: int) -> int:
	return maxi(_rest, PERIOD - _phase(beam))


func _is_read() -> bool:
	for agent: AgentCube in _director.squad.standing():
		if agent.number() == 2 and FloorMap.cell_of(agent.global_position) == _cell:
			return true
	return false


func _switch_off() -> void:
	GasFx.ring(_director, global_position, HALF, ShopStand.TECH)
	queue_free()


func _add_post(at: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.2, 0.9, 0.2)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.21, 0.24)
	mesh.material = mat
	var post: MeshInstance3D = MeshInstance3D.new()
	post.mesh = mesh
	post.position = at + Vector3.UP * 0.45
	add_child(post)
