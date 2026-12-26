class_name MeteorOrbit
extends CanvasLayer
## O chamado encontra o Meteoro em órbita: braços cruzados e olhos fechados sobre a Terra. O
## comunicador apita, ele abre os olhos e mergulha. O jogo espera parado até o fim da cena.

signal finished

const SPACE: Shader = preload("res://heroes/meteor/space.gdshader")
const EARTH: Shader = preload("res://heroes/meteor/earth.gdshader")
const AIR: Shader = preload("res://heroes/meteor/air.gdshader")
const GROUND: Texture2D = preload("res://heroes/meteor/terra.jpg")
const CLOUDS: Texture2D = preload("res://heroes/meteor/nuvens.jpg")

const FRAMES: int = 336
const SKIP_AFTER: int = 20
## Quadros em que o comunicador apita.
const CALLS: Array[int] = [84, 116, 148]
const CLOSE_UP: int = 104
const WAKE: int = 172
const RISE: int = 204
const DIVE: int = 238
const PLUNGE: int = 284
## Quadros do clarão, depois que o jogo já voltou a andar.
const VEIL_FRAMES: int = 16
const RADIUS: float = 40.0
const AIR_RADIUS: float = 41.6
const SUN: Vector3 = Vector3(0.72, 0.56, 0.3)
const EARTH_SPOT: Vector3 = Vector3(0.0, -43.2, -33.0)
## Para onde ele mergulha.
const DOWN: Vector3 = Vector3(-0.12, -0.78, -0.62)
const SIDE: Vector3 = Vector3(1.1, 0.0, 0.35)
## Distância até o chão no mergulho.
const REACH: float = 10.5
const SIGNAL: Color = Color(0.95, 0.2, 0.26)
const EYES: Color = Color(1.0, 0.94, 0.96)
const DAWN: Color = Color(1.0, 0.88, 0.89)

## Placa de quem chamou.
var tag: String = "1F"

var _frame: int = 0
var _port: SubViewport = SubViewport.new()
var _box: SubViewportContainer = SubViewportContainer.new()
var _camera: Camera3D = Camera3D.new()
var _hero: MeteorBody = MeteorBody.new()
var _earth: MeshInstance3D = MeshInstance3D.new()
var _ground: ShaderMaterial = ShaderMaterial.new()
var _sky: ShaderMaterial = ShaderMaterial.new()
var _flares: Array[MeshInstance3D] = []
var _signal: MeshInstance3D
var _veil: ColorRect = ColorRect.new()
var _caption: Label = Label.new()
var _rush: AudioStreamPlayer = AudioStreamPlayer.new()


static func play(on: Node, caller: String) -> MeteorOrbit:
	var orbit: MeteorOrbit = MeteorOrbit.new()
	orbit.tag = caller
	on.add_child(orbit)
	return orbit


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box.stretch = true
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_4X
	_box.add_child(_port)
	_build_space()
	_port.add_child(_hero)
	_signal = _flare(SIGNAL)
	for i: int in 2:
		_flares.append(_flare(EYES))
	_camera.near = 0.02
	_camera.far = 300.0
	_port.add_child(_camera)
	_add_caption()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	Sfx.dress(_rush, &"meteor_fall")
	add_child(_rush)
	_act(0.0)
	get_tree().paused = true


## Se a missão acabar no meio da cena, o jogo não fica preso.
func _exit_tree() -> void:
	if _frame < FRAMES:
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	if GameMenu.is_open and not Online.on():
		return
	_frame += 1
	if _frame >= FRAMES:
		_leave()
		return
	get_tree().paused = true
	var skip: bool = not Online.on() and Input.is_action_just_pressed("attack")
	if skip and _frame > SKIP_AFTER:
		_frame = FRAMES - 1
	_act(delta)


## Acabou: o jogo volta por baixo do clarão.
func _leave() -> void:
	if _frame == FRAMES:
		_box.queue_free()
		_caption.queue_free()
		get_tree().paused = false
		finished.emit()
	var left: float = 1.0 - float(_frame - FRAMES) / VEIL_FRAMES
	_veil.color = Color(DAWN, clampf(left, 0.0, 1.0))
	if left <= 0.0:
		queue_free()


func _act(delta: float) -> void:
	_ground.set_shader_parameter("drift", _frame * 0.00004)
	_hero.step(delta)
	# O corpo inteiro é o clipe `orbit`, nos mesmos quadros desta cena: ver herois.py.
	_hero.act(&"orbit", _frame)
	_float()
	_ring()
	_wake()
	if _frame >= RISE:
		_turn_down()
	_film()
	_write()
	var dark: float = 1.0 - clampf(_frame / 24.0, 0.0, 1.0)
	var white: float = smoothstep(FRAMES - 11.0, FRAMES - 2.0, _frame)
	_veil.color = Color(DAWN, white) if white > 0.0 else Color(0.0, 0.0, 0.0, dark)


## Sem peso: sobe, desce e gira devagar.
func _float() -> void:
	if _frame >= RISE:
		return
	_hero.position = Vector3(0.012 * sin(_frame * 0.019), 0.022 * sin(_frame * 0.035), 0.0)
	_hero.rotation = Vector3(
		0.05 * sin(_frame * 0.021),
		0.16 + 0.09 * sin(_frame * 0.017),
		0.07 * sin(_frame * 0.026 + 0.6)
	)


## A estrela do peito acende a cada apito.
func _ring() -> void:
	var since: int = 1000
	for call_frame: int in CALLS:
		if _frame == call_frame:
			Sfx.once(self, &"hero_call", -3.0)
		if _frame >= call_frame:
			since = _frame - call_frame
	var lit: float = clampf(1.0 - since / 26.0, 0.0, 1.0)
	_signal.position = _hero.star()
	_shine(_signal, lerpf(0.7, 0.26, lit), SIGNAL, lit if _frame < RISE else 0.0)


## Os olhos abrem de uma vez, num clarão, e continuam acesos.
func _wake() -> void:
	if _frame == WAKE:
		Sfx.once(self, &"hero_wake")
	var open: float = clampf((_frame - WAKE) / 5.0, 0.0, 1.0)
	var flash: float = open * exp(-maxf(_frame - WAKE - 5.0, 0.0) * 0.09)
	_hero.open_eyes(open, 0.7 + 2.0 * flash)
	var middle: Vector3 = _hero.eyes()
	for i: int in _flares.size():
		var side: Vector3 = _hero.global_basis.x.normalized() * MeteorBody.LASH.x * (i * 2 - 1)
		var lit: float = 0.25 * open + 0.75 * flash if _frame < RISE + 14 else 0.0
		_flares[i].position = middle + side + _hero.global_basis.z.normalized() * 0.012
		_shine(_flares[i], 0.1 + 0.24 * flash, EYES, lit)


## Toma impulso para cima, vira de cabeça e some para baixo, já em chamas.
func _turn_down() -> void:
	var wind_up: float = sin(clampf((_frame - RISE) / 34.0, 0.0, 1.0) * PI)
	var tip: float = smoothstep(RISE + 12.0, DIVE, _frame)
	# A cambalhota passa pelo lado, para a câmera ver.
	var head: Vector3 = Vector3.UP * (1.0 - tip) + DOWN * tip + SIDE * sin(tip * PI)
	head = head.normalized()
	var front: Vector3 = Vector3(0.16, 0.0, 1.0)
	front = (front - head * front.dot(head)).normalized()
	_hero.basis = Basis(head.cross(front), head, front)
	_hero.position = Vector3.UP * 0.12 * wind_up
	if _frame == DIVE - 4:
		_rush.play(0.9)
	_hero.burn(smoothstep(DIVE - 2.0, DIVE + 26.0, _frame))
	if _frame > PLUNGE:
		var gone: float = (_frame - PLUNGE) / float(FRAMES - PLUNGE)
		_hero.position = DOWN * REACH * pow(gone, 1.7)
		_burn_up(gone)


## De longe ele é só um ponto de fogo, e no fim o ponto acende tudo.
func _burn_up(gone: float) -> void:
	_signal.position = _hero.position
	var size: float = 0.9 + 2.2 * gone + 34.0 * pow(smoothstep(0.74, 1.0, gone), 2.0)
	_shine(_signal, size, Color(1.0, 0.45, 0.48), smoothstep(0.1, 0.45, gone))


func _film() -> void:
	_camera.fov = 36.0
	var shake: float = 0.0
	if _frame < CLOSE_UP:
		# Do planeta até ele.
		var t: float = smoothstep(0.0, CLOSE_UP + 40.0, _frame)
		_look(Vector3(1.5, 0.55, 4.6).lerp(Vector3(0.35, 0.02, 1.35), t), Vector3(0.0, 0.0, 0.0))
	elif _frame < RISE:
		var push: float = float(_frame - CLOSE_UP) / (RISE - CLOSE_UP)
		_camera.fov = lerpf(27.0, 21.0, push)
		# Sobe junto quando ele enche o peito e ergue a cabeça.
		var up: Vector3 = Vector3.UP * 0.022 * push
		_look(Vector3(0.1, 0.24, 0.92) + up, Vector3(0.0, 0.245, 0.0) + up)
	elif _frame < DIVE:
		_look(Vector3(0.75, -0.18, 1.75), Vector3(0.0, 0.05, 0.0))
	elif _frame < PLUNGE:
		var t: float = float(_frame - DIVE) / (PLUNGE - DIVE)
		shake = 0.012 * t
		_camera.fov = lerpf(40.0, 52.0, t)
		_look(Vector3(1.45, 0.5, 0.75), Vector3(0.0, -0.16, -0.16))
		_fall_faster(t)
	else:
		var t: float = float(_frame - PLUNGE) / (FRAMES - PLUNGE)
		shake = 0.02 * (1.0 - t)
		_camera.fov = 46.0
		_look(Vector3(3.4, 0.9, 0.9), DOWN * lerpf(1.0, 7.0, t))
	_camera.h_offset = shake * sin(_frame * 2.3) * float(GameSettings.value("shake"))
	_camera.v_offset = shake * cos(_frame * 3.1) * float(GameSettings.value("shake"))


## O planeta chega perto e corre embaixo dele.
func _fall_faster(t: float) -> void:
	_earth.position = EARTH_SPOT - DOWN * 4.0 * t * t
	_earth.rotate(Vector3.RIGHT, 0.0004 + 0.001 * t)
	_sky.set_shader_parameter("stretch", t * 0.8)


func _write() -> void:
	var line: String = "ÓRBITA DA TERRA"
	var age: int = _frame - 20
	if _frame >= CALLS[0]:
		line = "CHAMADA: %s" % tag
		age = _frame - CALLS[0]
	_caption.text = line.left(maxi(age / 2, 0))
	_caption.modulate = SIGNAL if _frame >= CALLS[0] else MenuStyle.INK
	_caption.visible = _frame < DIVE


func _look(from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(from, at)


## Acende um brilho: tamanho em metros e quanto dele aparece.
func _shine(node: MeshInstance3D, size: float, color: Color, lit: float) -> void:
	node.visible = lit > 0.01
	node.scale = Vector3.ONE * size
	FxArt.paint(node, Color(color, lit))


func _flare(color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = FxArt.card(FxArt.FLARE, color)
	node.visible = false
	_port.add_child(node)
	return node


func _build_space() -> void:
	_sky.shader = SPACE
	var dome: Sky = Sky.new()
	dome.sky_material = _sky
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = dome
	# O lado escuro dele recebe o azul da Terra.
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.42, 0.6, 1.0)
	air.ambient_light_energy = 0.38
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	_port.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.5
	sun.light_color = Color(1.0, 0.95, 0.96)
	_port.add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)
	_ground.shader = EARTH
	_ground.set_shader_parameter("ground", GROUND)
	_ground.set_shader_parameter("clouds", CLOUDS)
	_ground.set_shader_parameter("sun", SUN)
	_earth.mesh = _ball(RADIUS, _ground)
	_earth.position = EARTH_SPOT
	# A América do Sul embaixo dele.
	_earth.basis = Basis(Vector3.RIGHT, -1.0) * Basis(Vector3.UP, -2.2)
	_port.add_child(_earth)
	var shell_look: ShaderMaterial = ShaderMaterial.new()
	shell_look.shader = AIR
	shell_look.set_shader_parameter("sun", SUN)
	shell_look.set_shader_parameter("inner", RADIUS / AIR_RADIUS)
	var shell: MeshInstance3D = MeshInstance3D.new()
	shell.mesh = _ball(AIR_RADIUS, shell_look)
	_earth.add_child(shell)


func _ball(radius: float, look: Material) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 128
	mesh.rings = 64
	mesh.material = look
	return mesh


func _add_caption() -> void:
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.offset_left = 48.0
	_caption.offset_top = -84.0
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.add_theme_constant_override("outline_size", 10)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_caption)
