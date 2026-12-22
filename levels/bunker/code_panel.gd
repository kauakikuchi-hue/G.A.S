class_name CodePanel
extends Node3D
## Painel da saída: três bases, uma para cada pista. Ficar em cima troca o número de luzes.
## Com as três certas, o elevador abre.

signal solved

const MAX_DIGIT: int = 5
const SPACING: float = 3.0
const STEP_FRAMES: float = 26.0
const OFF: Color = Color(0.2, 0.22, 0.24)

var code: Array[int] = [1, 1, 1]
var shown: Array[int] = [1, 1, 1]

var _stations: Array[Station] = []
var _lights: Array[Array] = []
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(squad: Squad, new_code: Array[int]) -> void:
	code = new_code
	for i: int in 3:
		var at: Vector3 = Shop.SCREEN_RIGHT * (i - 1) * SPACING
		var station: Station = Station.new().setup(squad, 0, STEP_FRAMES)
		station.position = at
		station.people_only = true
		station.done.connect(_turn.bind(i))
		add_child(station)
		_stations.append(station)
		var sign_post: Node3D = Clue.icon(i as Clue.Kind)
		sign_post.position = at + Vector3(0.0, 1.9, 0.0) - Shop.SCREEN_DOWN * 0.9
		sign_post.rotation.y = PI * 0.25
		add_child(sign_post)
		var row: Array[StandardMaterial3D] = []
		for k: int in MAX_DIGIT:
			row.append(_lamp(at - Shop.SCREEN_DOWN * 0.9 + Shop.SCREEN_RIGHT * (k - 2) * 0.34))
		_lights.append(row)
	Sfx.dress(_sfx, &"click", -4.0)
	add_child(_sfx)
	_refresh()


func is_solved() -> bool:
	return shown == code


func _turn(index: int) -> void:
	shown[index] = shown[index] % MAX_DIGIT + 1
	_sfx.pitch_scale = 0.7 + shown[index] * 0.12
	_sfx.play()
	_refresh()
	if is_solved():
		Sfx.once(get_parent(), &"code_ok", -5.0)
		solved.emit()
	else:
		_stations[index].restart()


func _refresh() -> void:
	for i: int in 3:
		for k: int in MAX_DIGIT:
			var mat: StandardMaterial3D = _lights[i][k]
			mat.albedo_color = Color(ShopStand.TECH if k < shown[i] else OFF, 1.0)


func _lamp(at: Vector3) -> StandardMaterial3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.24, 0.24, 0.24)
	var mat: StandardMaterial3D = GasFx.material(OFF)
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at + Vector3.UP * 0.9
	node.rotation.y = PI * 0.25
	add_child(node)
	return mat
