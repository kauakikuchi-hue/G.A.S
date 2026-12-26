extends SceneTree
## Fotografa as figuras dos cartões de compra: cada mercadoria, cada melhoria e os cinco agentes,
## em fundo transparente, para ui/shop/cards/. Rode de novo quando uma peça ou um corpo mudar:
##   tools/godot/Godot_v4.8-stable_win64_console.exe --path . -s tools/shoot_cards.gd
## Com nomes depois de "--", refaz só essas. Figura nova precisa de Mipmaps ligado na importação.

const GOODS: String = "res://levels/lobby/props/goods/"
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const OUT: String = "res://ui/shop/cards/%s.png"
const AGENTS: int = 5
## Foto grande, recortada na peça e reduzida: todas enchem o cartão do mesmo jeito.
const SHOT: int = 1024
const SIDE: int = 384
const MARGIN: float = 0.05
const WARM_FRAMES: int = 6
## Até o corpo assentar na pose de espera.
const POSE_FRAMES: int = 40
const LENS: float = 22.0
## De onde se olha: giro para o lado e altura, em graus.
const YAW: float = 28.0
const PITCH: float = 20.0

var _stage: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	_build()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute((OUT % "x").get_base_dir())
	for file: String in ResourceLoader.list_directory(GOODS):
		if file.get_extension() == "glb" and (only.is_empty() or file.get_basename() in only):
			var good: Node3D = (load(GOODS + file) as PackedScene).instantiate() as Node3D
			await _shoot(file.get_basename(), good, WARM_FRAMES, PITCH)
	for number: int in range(1, AGENTS + 1):
		var id: String = "agent_%d" % number
		if only.is_empty() or id in only:
			await _shoot(id, _agent(number), POSE_FRAMES, PITCH * 0.4)
	quit()


## O agente sem marcador, barras nem sombra de jogo: só o corpo.
func _agent(number: int) -> Node3D:
	var agent: AgentCube = AGENT.instantiate() as AgentCube
	agent.tag = "%dF" % number
	agent.is_player = false
	agent.rotation.y = PI
	for child: Node in agent.get_children():
		if child is Node3D and child.name != &"Model":
			(child as Node3D).visible = false
	return agent


func _shoot(id: String, subject: Node3D, frames: int, pitch: float) -> void:
	_stage.add_child(subject)
	for i: int in frames:
		await physics_frame
	var box: AABB = _box_of(subject)
	var away: float = box.size.length() * 0.62 / tan(deg_to_rad(LENS) * 0.5)
	var from: Vector3 = Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(pitch))
	from = from.rotated(Vector3.UP, -deg_to_rad(YAW))
	_camera.look_at_from_position(box.get_center() + from * away, box.get_center())
	for i: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var shot: Image = _stage.get_texture().get_image()
	var used: Rect2i = shot.get_used_rect()
	var side: int = ceili(maxi(used.size.x, used.size.y) * (1.0 + MARGIN * 2.0))
	var card: Image = Image.create_empty(side, side, false, shot.get_format())
	card.blit_rect(shot, used, (Vector2i.ONE * side - used.size) / 2)
	card.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
	card.save_png(OUT % id)
	print(id, " ", used.size)
	subject.queue_free()
	await process_frame


func _box_of(subject: Node3D) -> AABB:
	return InteractGlow.box_of([subject] as Array[Node3D])


## Luz clara de um lado, roxa do outro e uma forte por trás: a peça preta não some no cartão preto.
func _build() -> void:
	_stage.size = Vector2i.ONE * SHOT
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_8X
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_stage)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.78, 0.74, 0.9)
	air.ambient_light_energy = 0.6
	_camera.environment = air
	_camera.fov = LENS
	_camera.near = 0.01
	_stage.add_child(_camera)
	_light(Vector3(-42.0, -38.0, 0.0), Color(1.0, 0.98, 1.0), 1.3)
	_light(Vector3(-18.0, 62.0, 0.0), Color(0.72, 0.52, 1.0), 1.0)
	_light(Vector3(-30.0, 168.0, 0.0), Color(0.86, 0.78, 1.0), 3.0)


func _light(turn: Vector3, color: Color, energy: float) -> void:
	var lamp: DirectionalLight3D = DirectionalLight3D.new()
	lamp.rotation_degrees = turn
	lamp.light_color = color
	lamp.light_energy = energy
	_stage.add_child(lamp)
