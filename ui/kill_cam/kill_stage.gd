class_name KillStage
extends Node3D
## O palco da morte: cenário, luz, câmera que acompanha, tela que abre e fecha em círculo, o
## letreiro e tudo o que voa e cai no chão.

## Uma coisa jogada tocou o chão pela primeira vez.
signal landed(bit: Node3D)

const TINTS: Array[Color] = [
	Color(0.4, 0.385, 0.43),
	Color(0.33, 0.18, 0.47),
	Color(0.55, 0.53, 0.58),
	Color(0.27, 0.255, 0.3)
]
const IRIS: Shader = preload("res://ui/kill_cam/iris.gdshader")
## Fundo de cartaz: pinceladas impressas no papel. O papel é branco; a cor é a do palco.
const PRINT: Texture2D = preload("res://ui/kill_cam/palco.jpg")
const GROUND: Texture2D = preload("res://levels/surface/piso.jpg")
## A impressão é "refeita" a cada tantos quadros, entre poucas posições, como desenho à mão.
const REDRAW: int = 9
const TURNS: Array[float] = [0.0, 0.016, -0.011, 0.007]
const GRAVITY: float = 0.0058
const FLOOR: float = 0.04
const CAMERA_EASE: float = 0.07
const SHAKE_FADE: float = 0.88
const EYE: Vector3 = Vector3(0.0, 1.15, 5.2)
const TARGET: Vector3 = Vector3(0.0, 0.78, 0.0)
## Faixas pretas em cima e embaixo, de cinema, em fração da tela.
const BARS: float = 0.12
## Marcas de quem é jogado: a altura em que repousa, o giro por quadro no ar, a posição em que
## se ajeita ao parar (sem ela, rola) e o tamanho da mancha que deixa.
const ROUND: StringName = &"round"
const SPIN: StringName = &"spin"
const SETTLE: StringName = &"settle"
const BLEEDS: StringName = &"bleeds"
const FX_DRAG: float = 0.93
const FX_START: float = 0.55
## Até esta parte da vida, o efeito está inteiro.
const FX_WHOLE: float = 0.25
const FX_SIZE: StringName = &"size"

var tint: Color = TINTS[0]
## O vidro da câmera: o que suja a lente entra aqui.
var lens: Control = Control.new()

var _camera: Camera3D = Camera3D.new()
var _eye: Vector3 = EYE + Vector3(0.5, 0.25, 1.1)
var _target: Vector3 = TARGET
var _eye_goal: Vector3 = EYE
var _target_goal: Vector3 = TARGET
var _shake: float = 0.0
var _age: int = 0
var _print: MeshInstance3D = MeshInstance3D.new()
var _iris: ShaderMaterial = ShaderMaterial.new()
var _card: PanelContainer = PanelContainer.new()
var _verdict: Label = MenuStyle.painted("", 46)
var _bits: Array[Node3D] = []
var _speeds: Array[Vector3] = []
## Fumaça, estrela e raio: peça, velocidade, idade e duração.
var _fx: Array[MeshInstance3D] = []
var _fx_speeds: Array[Vector3] = []
var _fx_ages: Array[Vector2] = []


## Monta o palco dentro desta camada de tela.
static func on(layer: CanvasLayer, color: Color) -> KillStage:
	var stage: KillStage = KillStage.new()
	stage.tint = color
	var back: ColorRect = ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var box: SubViewportContainer = SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.anchor_top = BARS
	box.anchor_bottom = 1.0 - BARS
	layer.add_child(box)
	var port: SubViewport = SubViewport.new()
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	box.add_child(port)
	port.add_child(stage)
	stage.lens.anchor_right = 1.0
	stage.lens.anchor_top = BARS
	stage.lens.anchor_bottom = 1.0 - BARS
	stage.lens.clip_contents = true
	stage.lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stage.lens)
	stage._add_iris(layer)
	stage._add_card(layer)
	return stage


func _ready() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = tint
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color.WHITE
	air.ambient_light_energy = 0.75
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	_lay_ground()
	_hang_print()
	_camera.fov = 25.0
	add_child(_camera)
	_aim_camera()
	_camera.current = true


func _lay_ground() -> void:
	var ground: MeshInstance3D = (
		cube(self, Vector3(34.0, 0.2, 14.0), Vector3(0.0, -0.1, 0.0), tint) as MeshInstance3D
	)
	var mat: StandardMaterial3D = (ground.mesh as BoxMesh).material as StandardMaterial3D
	# O concreto é cinza médio: em dobro, devolve a cor do palco.
	var tone: Color = tint.darkened(0.12).srgb_to_linear() * 4.6
	mat.albedo_color = Color(tone.r, tone.g, tone.b).linear_to_srgb()
	mat.albedo_texture = GROUND
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.2
	mat.roughness = 0.9


func _hang_print() -> void:
	var paper: StandardMaterial3D = StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.albedo_texture = PRINT
	paper.albedo_color = tint.lightened(0.14)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(23.0, 13.0)
	sheet.material = paper
	_print.mesh = sheet
	_print.position = Vector3(0.0, 0.9, -6.9)
	add_child(_print)


## Um quadro: câmera, fundo e o que está no ar. `held` = a pausa do golpe.
func step(held: bool) -> void:
	_age += 1
	_shake *= SHAKE_FADE
	if not held:
		_eye = _eye.lerp(_eye_goal, CAMERA_EASE)
		_target = _target.lerp(_target_goal, CAMERA_EASE)
		_print.rotation.z = TURNS[_age / REDRAW % TURNS.size()]
		_fly()
		_blow()
	_aim_camera()


func eye() -> Vector3:
	return _eye


## Para onde a câmera vai, sem pressa.
func look(eye: Vector3, target: Vector3) -> void:
	_eye_goal = eye
	_target_goal = target


## Tremor do golpe; quem o reduziu nas opções recebe menos.
func shake(amount: float) -> void:
	_shake = amount * float(GameSettings.value("shake"))


## De 0 (tudo preto) a 1 (tela aberta), fechando na altura do corpo.
func open_iris(amount: float) -> void:
	_iris.set_shader_parameter("open", clampf(amount, 0.0, 1.0))


## O círculo fecha em volta deste ponto do palco.
func focus_iris(at: Vector3) -> void:
	var port: Vector2 = Vector2(_camera.get_viewport().size)
	if port.x < 1.0 or _camera.is_position_behind(at):
		return
	var on_box: Vector2 = _camera.unproject_position(at) / port
	var on_screen: Vector2 = Vector2(on_box.x, lerpf(BARS, 1.0 - BARS, on_box.y))
	var edge: Vector2 = Vector2(0.2, 0.25)
	_iris.set_shader_parameter("center", on_screen.clamp(edge, Vector2.ONE - edge))


## O tranco do golpe: a câmera pula para perto e volta sozinha.
func punch() -> void:
	_eye = _eye.lerp(_target, 0.13 * float(GameSettings.value("shake")))


## O letreiro bate na tela: grande e torto, depois no lugar. `age` conta desde que apareceu.
func stamp(text: String, age: int) -> void:
	_verdict.text = text
	_card.visible = true
	var t: float = clampf(age / 7.0, 0.0, 1.0)
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * lerpf(2.4, 1.0, t * t)
	_card.modulate.a = t
	_card.rotation = lerpf(-0.12, -0.025, t)


func throw(node: Node3D, speed: Vector3) -> void:
	_bits.append(node)
	_speeds.append(speed)


## Fumaça, brilho ou raio que voa, cresce e se desfaz, sempre de frente.
func show_fx(
	look: Shader, at: Vector3, size: float, color: Color, life: float, speed: Vector3
) -> void:
	var node: MeshInstance3D = FxArt.card(look, color)
	node.set_meta(FX_SIZE, size)
	node.position = at
	node.scale = Vector3.ONE * size * FX_START
	add_child(node)
	_fx.append(node)
	_fx_speeds.append(speed)
	_fx_ages.append(Vector2(0.0, life))


## Nuvem de fumaça desta cor.
func cloud(at: Vector3, count: int, color: Color, push: float = 1.0) -> void:
	for i: int in count:
		var angle: float = i * 2.4
		var speed: Vector3 = Vector3(cos(angle) * 0.03, 0.014 + 0.008 * (i % 3), sin(angle) * 0.02)
		var size: float = 0.42 + 0.16 * (i % 3)
		show_fx(FxArt.PUFF, at, size, color, 42.0 + 5.0 * (i % 4), speed * push)


func stars(at: Vector3, count: int, color: Color) -> void:
	for i: int in count:
		var angle: float = i * TAU / count + 0.3
		var speed: Vector3 = Vector3(cos(angle) * 0.085, 0.03 + sin(angle) * 0.075, 0.02)
		show_fx(FxArt.GLINT, at, 0.42 + 0.14 * (i % 3), color, 34.0 + 4.0 * (i % 3), speed)


## Poeira rasteira de quem cai ou pisa forte.
func dust(at: Vector3, count: int = 8) -> void:
	for i: int in count:
		var angle: float = i * TAU / count
		var speed: Vector3 = Vector3(cos(angle) * 0.055, 0.006, sin(angle) * 0.03)
		var from: Vector3 = at + Vector3.UP * 0.1
		show_fx(FxArt.PUFF, from, 0.34 + 0.1 * (i % 2), tint.lightened(0.4), 30.0, speed)


func cube(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> Node3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _solid(parent, mesh, at, color)


func ball(parent: Node3D, radius: float, at: Vector3, color: Color) -> Node3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _solid(parent, mesh, at, color)


func _solid(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> Node3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _fly() -> void:
	for i: int in _bits.size():
		var bit: Node3D = _bits[i]
		if bit.position.y <= _rest(bit) and _speeds[i].y <= 0.0:
			_land(bit, i)
			continue
		_speeds[i].y -= GRAVITY
		bit.position += _speeds[i]
		bit.rotation += bit.get_meta(SPIN, Vector3(0.0, 0.0, 0.1))


func _rest(bit: Node3D) -> float:
	return bit.get_meta(ROUND, FLOOR)


## Quica uma vez; depois se ajeita ou rola até parar.
func _land(bit: Node3D, index: int) -> void:
	bit.position.y = _rest(bit)
	if _speeds[index].y < -0.03:
		landed.emit(bit)
		_speeds[index].y *= -0.4
		_speeds[index].x *= 0.6
		bit.position.y += 0.005
		return
	_speeds[index] = Vector3(_speeds[index].x * 0.93, 0.0, _speeds[index].z * 0.9)
	bit.position += _speeds[index]
	if not bit.has_meta(SETTLE):
		bit.rotation.z -= _speeds[index].x / _rest(bit)
		return
	var still: Vector3 = bit.get_meta(SETTLE)
	bit.rotation = Vector3(
		lerp_angle(bit.rotation.x, still.x, 0.22),
		lerp_angle(bit.rotation.y, still.y, 0.22),
		lerp_angle(bit.rotation.z, still.z, 0.22)
	)


func _blow() -> void:
	for i: int in range(_fx.size() - 1, -1, -1):
		var node: MeshInstance3D = _fx[i]
		_fx_ages[i].x += 1.0
		var t: float = _fx_ages[i].x / _fx_ages[i].y
		if t >= 1.0:
			node.queue_free()
			_fx.remove_at(i)
			_fx_speeds.remove_at(i)
			_fx_ages.remove_at(i)
			continue
		_fx_speeds[i] *= FX_DRAG
		node.position += _fx_speeds[i]
		var size: float = node.get_meta(FX_SIZE)
		node.scale = Vector3.ONE * size * lerpf(FX_START, 1.5, sqrt(t))
		FxArt.erode(node, inverse_lerp(FX_WHOLE, 1.0, t))


func _aim_camera() -> void:
	var push: Vector3 = Vector3(sin(_age * 2.3), cos(_age * 3.1), 0.0) * _shake
	_camera.look_at_from_position(_eye + push, _target + push * 0.6)


func _add_iris(layer: CanvasLayer) -> void:
	_iris.shader = IRIS
	var cover: ColorRect = ColorRect.new()
	cover.material = _iris
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)
	open_iris(0.0)


func _add_card(layer: CanvasLayer) -> void:
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -26.0
	var box: StyleBoxFlat = MenuStyle.chip_box(Color.TRANSPARENT, 0)
	box.content_margin_left = 40.0
	box.content_margin_right = 40.0
	box.content_margin_top = 16.0
	box.content_margin_bottom = 18.0
	_card.add_theme_stylebox_override("panel", box)
	MenuStyle.sew(_card, 14.0)
	_card.add_child(_verdict)
	_card.visible = false
	layer.add_child(_card)
