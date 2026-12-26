class_name Clue
extends Node3D
## Pista de um dígito da senha, sem texto: riscos na parede, um rádio que apita ou corpos no
## chão. O jogador conta.

enum Kind { MARKS, RADIO, BODIES }

const FEATURES: Array[StringName] = [&"marks", &"radio", &"bodies"]
const BODY: PackedScene = preload("res://agents/agent_1/agent_1.glb")
const RADIO: PackedScene = preload("res://levels/bunker/pieces/radio_campo.glb")
const PAINT: Color = Color(0.86, 0.845, 0.89)
const BEEP_FRAMES: int = 26
const SILENCE_FRAMES: int = 110
## A ponta da antena do rádio, e até onde vai a onda de cada apito.
const ANTENNA: Vector3 = Vector3(-0.27, 1.5, -0.1)
const WAVE: float = 1.3

var kind: Kind = Kind.MARKS
var digit: int = 1

var _frame: int = 0
var _lamp: StandardMaterial3D = GasFx.material(GasFx.TECH)
var _sfx: AudioStreamPlayer3D


static func make(new_kind: Kind, new_digit: int) -> Clue:
	var clue: Clue = Clue.new()
	clue.kind = new_kind
	clue.digit = new_digit
	return clue


## Sinal pequeno do tipo de pista, para o painel mostrar qual dígito é qual.
static func icon(of: Kind) -> Node3D:
	var node: Node3D = Node3D.new()
	match of:
		Kind.MARKS:
			for i: int in 3:
				node.add_child(_stroke(Vector3((i - 1) * 0.16, 0.0, 0.0), 0.42, 0.07))
		Kind.RADIO:
			var radio: Node3D = RADIO.instantiate()
			radio.scale = Vector3.ONE * 0.6
			radio.position = Vector3(0.0, -0.3, 0.0)
			node.add_child(radio)
		Kind.BODIES:
			var body: Node3D = fallen(Vector3.ZERO, 0.0)
			body.scale = Vector3.ONE * 0.62
			node.add_child(body)
	return node


func _ready() -> void:
	match kind:
		Kind.MARKS:
			_scratch_wall()
		Kind.RADIO:
			_place_radio()
		Kind.BODIES:
			for i: int in digit:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / digit + 0.4) * 1.5
				add_child(fallen(out, i * 2.3))


func _physics_process(_delta: float) -> void:
	if kind != Kind.RADIO:
		return
	_frame = (_frame + 1) % (digit * BEEP_FRAMES + SILENCE_FRAMES)
	var talking: bool = _frame < digit * BEEP_FRAMES
	var on: bool = talking and _frame % BEEP_FRAMES < BEEP_FRAMES / 2
	_lamp.albedo_color = Color(GasFx.TECH if on else Color(0.12, 0.16, 0.18), 1.0)
	if talking and _frame % BEEP_FRAMES == 0:
		_sfx.play()
		GasFx.ring(self, global_position, WAVE, GasFx.TECH)


## Riscos feitos à mão: cada um com altura e inclinação um pouco diferentes.
func _scratch_wall() -> void:
	for i: int in digit:
		var stroke: MeshInstance3D = _stroke(
			Vector3((i - (digit - 1) * 0.5) * 0.36, 1.1 + 0.05 * (i % 2), 0.0), 0.95, 0.12
		)
		stroke.rotation.z = 0.1 * sin(i * 2.7)
		add_child(stroke)


func _place_radio() -> void:
	var radio: Node3D = RADIO.instantiate()
	add_child(radio)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.08
	ball.height = 0.16
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = _lamp
	var lamp: MeshInstance3D = MeshInstance3D.new()
	lamp.mesh = ball
	lamp.position = ANTENNA
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radio.add_child(lamp)
	_sfx = AudioStreamPlayer3D.new()
	Sfx.dress(_sfx, &"click")
	_sfx.pitch_scale = 0.6
	_sfx.unit_size = 6.0
	add_child(_sfx)


static func _stroke(at: Vector3, tall: float, wide: float) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(wide, tall, 0.03)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = PAINT
	mat.emission_enabled = true
	mat.emission = PAINT
	mat.emission_energy_multiplier = 0.35
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	return node


## Agente de outra equipe, caído.
static func fallen(at: Vector3, yaw: float) -> Node3D:
	var body: Node3D = BODY.instantiate()
	body.position = at
	body.rotation.y = yaw
	body.scale = Vector3.ONE * 1.4
	var player: AnimationPlayer = (
		body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	)
	body.ready.connect(
		func() -> void:
			player.play("death")
			player.seek(player.get_animation("death").length, true)
			player.pause()
	)
	return body
