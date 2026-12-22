class_name KillCam
extends CanvasLayer
## A morte do agente como espetáculo: palco de papelão, quem matou e um jeito ridículo de
## morrer para cada um. Com menos gore, saem as entranhas e entram estrelas e fumaça.

signal finished

const BODY: PackedScene = preload("res://agents/agent_1/agent_1.glb")
const SLICE: Shader = preload("res://ui/kill_cam/slice.gdshader")
const FRAMES: int = 190
const SKIP_AFTER: int = 25
const NECK: float = 0.53
const GUTS: Color = Color(0.93, 0.45, 0.5)
const BLOOD: Color = Color(0.72, 0.05, 0.09)
const STAGES: Array[Color] = [
	Color(0.55, 0.08, 0.12), Color(0.16, 0.2, 0.42), Color(0.42, 0.3, 0.1), Color(0.12, 0.36, 0.3)
]

var style: AttackData.Death = AttackData.Death.BITE
var calm: bool = false

var _frame: int = 0
var _stage: Node3D = Node3D.new()
var _low: Node3D
var _high: Node3D
var _killer: Node3D
var _skins: Array[ShaderMaterial] = []
var _bits: Array[Node3D] = []
var _speeds: Array[Vector3] = []
var _hit: AudioStreamPlayer = AudioStreamPlayer.new()
var _noise: AudioStreamPlayer = AudioStreamPlayer.new()


static func play(on: Node, how: AttackData.Death) -> KillCam:
	var cam: KillCam = KillCam.new()
	cam.style = how
	cam.calm = GameSettings.value("less_gore")
	on.add_child(cam)
	return cam


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_stage()
	_low = _body(-10.0, NECK)
	_high = _body(NECK, 10.0)
	_killer = Node3D.new()
	_stage.add_child(_killer)
	_hit.stream = SfxSynth.make_hit()
	_noise.stream = SfxSynth.make_roar()
	add_child(_hit)
	add_child(_noise)
	_set_up()


func _physics_process(_delta: float) -> void:
	_frame += 1
	_fly_bits()
	_act()
	var skip: bool = (
		not Online.on() and Input.is_action_just_pressed("attack") and _frame > SKIP_AFTER
	)
	if _frame >= FRAMES or skip:
		finished.emit()
		queue_free()


func _set_up() -> void:
	match style:
		AttackData.Death.BITE:
			_beast("res://enemies/models/investida.glb", "walk", 1.5, 2.0)
			_noise.pitch_scale = 1.5
		AttackData.Death.FLAT:
			_beast("res://enemies/models/tanque.glb", "idle", 2.6, 1.0).rotation.y = 0.5
			_noise.pitch_scale = 0.6
		AttackData.Death.HOLE:
			_beast("res://enemies/models/atirador.glb", "walk", 1.8, 1.0)
		AttackData.Death.SWALLOW:
			_beast("res://enemies/models/devorador.glb", "walk", 2.2, 2.0)
		AttackData.Death.FRIEND:
			var friend: Node3D = BODY.instantiate()
			friend.scale = Vector3.ONE * 1.1
			_killer.add_child(friend)
			_pose(friend, "aim")
			friend.rotation.y = PI * 0.5
		AttackData.Death.METEOR:
			_beast("res://heroes/models/meteoro.glb", "cheer", 2.2, 1.0).rotation.y = 0.3
	_killer.position = Vector3(-4.0, 0.0, 0.0)
	if style in [AttackData.Death.FLAT, AttackData.Death.METEOR]:
		_killer.position = Vector3(0.0, 5.0, 0.0)


func _act() -> void:
	match style:
		AttackData.Death.BITE:
			_act_bite()
		AttackData.Death.FLAT, AttackData.Death.METEOR:
			_act_flat()
		AttackData.Death.HOLE:
			_act_hole()
		AttackData.Death.SWALLOW:
			_act_swallow()
		AttackData.Death.ZAP:
			_act_zap()
		AttackData.Death.FRIEND:
			_act_friend()


## A fera leva a cabeça; o corpo apalpa o pescoço, confere duas vezes e cai.
func _act_bite() -> void:
	_killer.position.x = lerpf(-4.0, 4.5, smoothstep(24.0, 58.0, _frame))
	_killer.position.y = 0.5 * absf(sin(_frame * 0.24))
	if _frame == 24:
		_noise.play()
	if _frame == 41:
		_bang(Vector3(0.0, NECK * 1.4, 0.0), 12)
	if _frame > 41:
		_high.position = _killer.position + Vector3(0.35, 0.1, 0.0)
		_high.rotation.z = -0.6
	if _frame > 60 and _frame < 125:
		_low.rotation.y = 0.5 * sin(_frame * 0.13)
		_low.position.y = 0.04 * absf(sin(_frame * 0.4))
	_topple(125)


## Vira panqueca; o que estava dentro sai pelos lados.
func _act_flat() -> void:
	_high.position = Vector3.ZERO
	if _frame < 34:
		_high.rotation.x = -0.35 * smoothstep(12.0, 26.0, _frame)
		return
	if _frame <= 42:
		_killer.position.y = lerpf(5.0, 0.12, (_frame - 34) / 8.0)
		return
	if _frame == 43:
		_noise.play()
		_bang(Vector3(0.0, 0.15, 0.0), 20)
		for part: Node3D in [_low, _high]:
			part.scale = Vector3(2.5, 0.09, 2.5)
			part.rotation = Vector3.ZERO
	if _frame > 95:
		_killer.position.x = 4.5 * smoothstep(95.0, 135.0, _frame)
		_killer.position.y = 0.12 + 0.6 * absf(sin(_frame * 0.2))
	if _frame > 140:
		var peel: float = 0.09 + 0.05 * absf(sin(_frame * 0.5))
		_low.scale.y = peel
		_high.scale.y = peel


## Um espinho atravessa a barriga; ele olha pelo buraco.
func _act_hole() -> void:
	_killer.position.x = lerpf(-4.0, -2.3, smoothstep(0.0, 22.0, _frame))
	if _frame == 36:
		_bang(Vector3(0.2, 0.5, 0.0), 14)
		_tear(Vector2(0.0, 0.34), 0.1)
		var spike: Node3D = _cube(
			_stage, Vector3(0.9, 0.1, 0.1), Vector3(0.3, 0.5, 0), Color(1.0, 0.9, 0.7)
		)
		_throw(spike, Vector3(0.2, 0.0, 0.0))
	if _frame > 55 and _frame < 125:
		_high.rotation.x = 0.5 * smoothstep(55.0, 75.0, _frame)
	_topple(125)


## Engolido inteiro. Sobra um arroto e a máscara.
func _act_swallow() -> void:
	var near: float = smoothstep(10.0, 40.0, _frame)
	_killer.position.x = lerpf(-4.0, -1.1, near)
	if _frame < 48:
		_killer.scale = Vector3.ONE * (1.0 + 0.35 * near)
		return
	if _frame == 48:
		_noise.play()
		_bang(Vector3(0.0, 0.8, 0.0), 8)
		_low.visible = false
		_high.visible = false
		_killer.position.x = 0.0
	var chew: float = 0.13 * sin(_frame * 0.45) * float(_frame < 115)
	_killer.scale = Vector3(1.35 - chew, 1.35 + chew, 1.35 - chew)
	if _frame == 128:
		_noise.pitch_scale = 0.45
		_noise.play()
		_high.visible = true
		_high.position = Vector3(0.9, 0.7, 0.3)
		_throw(_high, Vector3(0.05, 0.07, 0.01))


## Choque: pisca, treme e vira carvão.
func _act_zap() -> void:
	if _frame > 25 and _frame < 95:
		var on: bool = _frame % 8 < 4
		_burn(Color(3.0, 3.4, 4.0) if on else Color(0.15, 0.2, 0.3))
		_low.position.x = 0.05 * sin(_frame * 2.1)
		_high.position.x = _low.position.x
		if _frame % 16 == 0:
			_hit.pitch_scale = 2.0
			_hit.play()
	if _frame == 95:
		_burn(Color(0.05, 0.05, 0.05))
		_puff(Vector3(0.0, 0.9, 0.0), 10, Color(0.25, 0.25, 0.27))
	if _frame > 135:
		var ash: float = maxf(1.0 - (_frame - 135) / 22.0, 0.05)
		_low.scale.y = 1.4 * ash
		_high.scale.y = 1.4 * ash


## Foi um colega. Ele olha para o lado como se não fosse com ele.
func _act_friend() -> void:
	_killer.position.x = -2.2
	if _frame == 34:
		_bang(Vector3(0.1, 0.9, 0.0), 14)
		_tear(Vector2(0.0, 0.7), 0.09)
	if _frame > 62:
		_killer.rotation.y = PI * smoothstep(62.0, 80.0, _frame)
		_killer.position.x = -2.2 - 3.0 * smoothstep(100.0, 170.0, _frame)
	_topple(90)


## O corpo cai duro para trás a partir deste quadro.
func _topple(from: int) -> void:
	if _frame < from:
		return
	var t: float = clampf((_frame - from) / 18.0, 0.0, 1.0)
	_low.rotation = Vector3(0.0, 0.0, -PI * 0.5 * t * t)
	if style != AttackData.Death.BITE:
		_high.rotation = _low.rotation
	if _frame == from + 18:
		_hit.pitch_scale = 0.6
		_hit.play()


## Golpe: clarão, som e o que sai de dentro.
func _bang(at: Vector3, count: int) -> void:
	_hit.play()
	if calm:
		_puff(at, count / 2, Color(0.95, 0.95, 0.9))
		_puff(at, count / 2, Coin.COLOR)
		return
	_puff(at, count, BLOOD)
	var rope: Node3D = Node3D.new()
	_stage.add_child(rope)
	for i: int in 9:
		var link: Node3D = _ball(rope, 0.075, Vector3(0.11 * i, 0.08 * sin(i * 1.4), 0), GUTS)
		link.scale.x = 1.4
	rope.position = at
	rope.rotation.z = 0.7
	_throw(rope, Vector3(0.03, 0.08, 0.01))
	var bone: Node3D = _cube(_stage, Vector3(0.34, 0.08, 0.08), at, Color(0.95, 0.92, 0.82))
	_throw(bone, Vector3(-0.03, 0.11, 0.02))


func _puff(at: Vector3, count: int, tint: Color) -> void:
	for i: int in count:
		var angle: float = i * 2.4
		var bit: Node3D = _ball(_stage, 0.05 + 0.035 * (i % 3), at, tint)
		_throw(bit, Vector3(cos(angle) * 0.045, 0.05 + 0.02 * (i % 4), sin(angle) * 0.03))


func _throw(node: Node3D, speed: Vector3) -> void:
	_bits.append(node)
	_speeds.append(speed)


func _fly_bits() -> void:
	for i: int in _bits.size():
		var bit: Node3D = _bits[i]
		if bit.position.y <= 0.04 and _speeds[i].y <= 0.0:
			bit.position.y = 0.04
			continue
		_speeds[i].y -= 0.0042
		bit.position += _speeds[i]
		bit.rotation.z += 0.1


func _tear(at: Vector2, size: float) -> void:
	for mat: ShaderMaterial in _skins:
		mat.set_shader_parameter("hole_at", at)
		mat.set_shader_parameter("hole", size)


func _burn(tint: Color) -> void:
	for mat: ShaderMaterial in _skins:
		mat.set_shader_parameter("burn", tint)


## Metade do corpo: a mesma pose, cortada na altura do pescoço.
func _body(from_y: float, to_y: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	_stage.add_child(holder)
	var model: Node3D = BODY.instantiate()
	model.scale = Vector3.ONE * 1.4
	model.rotation.y = 0.35
	holder.add_child(model)
	_pose(model, "idle")
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var source: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SLICE
		mat.set_shader_parameter("skin", source.albedo_texture if source else null)
		mat.set_shader_parameter("from_y", from_y)
		mat.set_shader_parameter("to_y", to_y)
		mesh.material_override = mat
		_skins.append(mat)
	return holder


func _pose(model: Node3D, anim: String) -> void:
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	(found[0] as AnimationPlayer).play(anim)


func _build_stage() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box: SubViewportContainer = SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Faixas pretas em cima e embaixo, de cinema.
	box.anchor_top = 0.14
	box.anchor_bottom = 0.86
	add_child(box)
	var port: SubViewport = SubViewport.new()
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	box.add_child(port)
	port.add_child(_stage)
	var tint: Color = STAGES[int(style) % STAGES.size()]
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = tint
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color.WHITE
	air.ambient_light_energy = 0.75
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	_stage.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0.0)
	sun.shadow_enabled = true
	_stage.add_child(sun)
	_cube(_stage, Vector3(30.0, 0.2, 12.0), Vector3(0.0, -0.1, 0.0), tint.darkened(0.35))
	# Raios de luz no fundo, como vinheta de desenho.
	for i: int in 9:
		var ray: Node3D = _cube(
			_stage, Vector3(0.7, 26.0, 0.1), Vector3(0.0, 1.0, -7.0), tint.lightened(0.12)
		)
		ray.rotation.z = i * PI / 9.0 + 0.1
	var camera: Camera3D = Camera3D.new()
	camera.fov = 25.0
	_stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.25, 6.2), Vector3(0.0, 0.85, 0.0))
	camera.current = true


## O culpado de verdade, virado para a vítima.
func _beast(path: String, clip: String, size: float, pace: float) -> Node3D:
	var model: Node3D = (load(path) as PackedScene).instantiate()
	model.scale = Vector3.ONE * size
	model.rotation.y = PI * 0.5
	_killer.add_child(model)
	var anim: AnimationPlayer = (
		model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	)
	anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	anim.speed_scale = pace
	anim.play(clip)
	return model


func _cube(on: Node3D, size: Vector3, at: Vector3, tint: Color) -> Node3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _solid(on, mesh, at, tint)


func _ball(on: Node3D, radius: float, at: Vector3, tint: Color) -> Node3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _solid(on, mesh, at, tint)


func _solid(on: Node3D, mesh: PrimitiveMesh, at: Vector3, tint: Color) -> Node3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.6
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	on.add_child(node)
	return node
