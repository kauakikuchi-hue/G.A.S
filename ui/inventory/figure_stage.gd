class_name FigureStage
extends SubViewport
## O estúdio de uma foto: o corpo do agente parado de frente, vivo, ou a arma que ele tem na mão,
## de lado. São os modelos do jogo, sem nada das regras: nenhum deles entra na luta.

const FAR: float = 6.2
## O corpo: a altura que a foto mostra, em metros, e o meio dela.
const BODY_TALL: float = 1.446
const BODY_MIDDLE: Vector3 = Vector3(0.0, 0.63, 0.0)
const BODY_YAW: float = -26.0
## Quanto a foto desliza para a direita: a arma comprida precisa caber.
const BODY_ASIDE: float = 0.07
const BODY_PITCH: float = -5.0
const POSE: StringName = &"idle"
## A arma vista um pouco de cima.
const WEAPON_TILT: float = 0.3
## Folga em volta da arma, para a sombra dela caber.
const ROOM: float = 1.02
const HAND: NodePath = ^"Rig/Armature/Skeleton3D/Hand"
const RIG: NodePath = ^"Rig"
const PLAYER: NodePath = ^"Rig/AnimationPlayer"
const AMBIENT: Color = Color(0.84, 0.8, 0.92)
## Frente quente, lado roxo e um contorno forte por trás: giro, cor e força de cada luz.
const LIGHTS: Array[Array] = [
	[Vector3(-40.0, -40.0, 0.0), Color(1.0, 0.97, 0.94), 1.7, 2.4],
	[Vector3(-14.0, 70.0, 0.0), Color(0.72, 0.52, 1.0), 1.3, 2.6],
	[Vector3(-32.0, 165.0, 0.0), Color(0.9, 0.84, 1.0), 3.4, 3.4],
]
## Foto maior que isto não melhora nada na tela.
const MAX_SIDE: float = 1600.0

var _camera: Camera3D = Camera3D.new()
var _figure: Node3D
var _is_weapon: bool = false


func setup(is_weapon: bool) -> FigureStage:
	_is_weapon = is_weapon
	return self


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	gui_disable_input = true
	size = Vector2i(8, 8)


func _ready() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = AMBIENT
	air.ambient_light_energy = 0.75
	_camera.environment = air
	_camera.near = 0.01
	add_child(_camera)
	for each: Array in LIGHTS:
		var lamp: DirectionalLight3D = DirectionalLight3D.new()
		lamp.rotation_degrees = each[0]
		lamp.light_color = each[1]
		lamp.light_energy = each[3] if _is_weapon else each[2]
		add_child(lamp)


## Quantos pontos de verdade a foto ocupa na tela.
func fit(points: Vector2) -> void:
	var most: float = maxf(points.x, points.y)
	var wanted: Vector2i = Vector2i(points * minf(1.0, MAX_SIDE / maxf(most, 1.0))).max(
		Vector2i.ONE * 8
	)
	if wanted == size:
		return
	size = wanted
	if _figure:
		_aim()


## Põe no estúdio o corpo deste agente, ou a arma dele.
func show_agent(agent: AgentCube) -> void:
	if _figure:
		_figure.queue_free()
		_figure = null
	var scene: PackedScene = _body_of(agent)
	if scene == null:
		return
	var body: Node3D = scene.instantiate() as Node3D
	if _is_weapon:
		_figure = _take_weapon(body)
		_strip(body)
		body.free()
		add_child(_figure)
	else:
		_figure = _undress(body)
	_aim()


## O corpo que o jogo usa para este número.
static func _body_of(agent: AgentCube) -> PackedScene:
	var bodies: Array[PackedScene] = (agent.get_node("Model") as AgentLook).bodies
	var at: int = agent.number() - 1
	return bodies[at] if at >= 0 and at < bodies.size() else null


## Só o boneco: sem o código que o liga a um agente de verdade, nem o nó que esse código já trazia.
func _undress(body: Node3D) -> Node3D:
	var skin: Texture2D = body.get(&"skin") as Texture2D
	var tall: float = body.get(&"model_scale")
	_strip(body)
	(body.get_node(RIG) as Node3D).scale = Vector3.ONE * tall
	add_child(body)
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		BodySkin.wear(part, Color.WHITE, skin if part.name.begins_with("agente") else null)
	var player: AnimationPlayer = body.get_node(PLAYER) as AnimationPlayer
	player.get_animation(POSE).loop_mode = Animation.LOOP_LINEAR
	player.play(POSE)
	return body


static func _strip(body: Node3D) -> void:
	var spare: Node = body.get(&"_tree") as Node
	body.set_script(null)
	if spare and not spare.is_inside_tree():
		spare.free()


static func _take_weapon(body: Node3D) -> Node3D:
	for node: Node in body.get_node(HAND).get_children():
		if not node is Marker3D and node is Node3D:
			var weapon: Node3D = node.duplicate() as Node3D
			weapon.transform = Transform3D.IDENTITY
			return weapon
	return Node3D.new()


func _aim() -> void:
	if _is_weapon:
		_aim_at_weapon()
		# Peça parada: uma foto basta.
		render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var from: Vector3 = Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(BODY_PITCH)).rotated(
		Vector3.UP, deg_to_rad(BODY_YAW)
	)
	_camera.fov = rad_to_deg(2.0 * atan(BODY_TALL * 0.5 / FAR))
	var aside: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(BODY_YAW)) * BODY_ASIDE
	var middle: Vector3 = BODY_MIDDLE + aside
	_camera.look_at_from_position(middle + from * FAR, middle)


## Pelo lado mais fino, com o cano deitado, do maior tamanho que cabe. É o lado que a luz pega; quem
## mostra a foto a espelha, para o cano apontar para a direita.
func _aim_at_weapon() -> void:
	var box: AABB = InteractGlow.box_of([_figure] as Array[Node3D], true)
	if not box.has_surface():
		return
	var thin: int = box.size.min_axis_index()
	var long: int = box.size.max_axis_index()
	var look: Vector3 = Vector3.ZERO
	look[thin] = 1.0
	var up: Vector3 = Vector3.ZERO
	up[3 - thin - long] = 1.0
	look = (up * WEAPON_TILT - look).normalized()
	var middle: Vector3 = box.get_center()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.look_at_from_position(middle + look * 3.0, middle, up)
	var inside: Transform3D = _camera.global_transform.affine_inverse()
	var seen: Rect2 = Rect2()
	for i: int in 8:
		var corner: Vector3 = inside * box.get_endpoint(i)
		var spot: Vector2 = Vector2(corner.x, corner.y)
		seen = seen.expand(spot) if i > 0 else Rect2(spot, Vector2.ZERO)
	var shape: float = float(size.x) / size.y
	_camera.size = maxf(seen.size.y, seen.size.x / shape) * ROOM
