extends SceneTree
## Tira as fotos de equipe dos quadros do bar, com os bonecos do próprio jogo.
## Depois fotos.py revela.
## Uso: godot --path . --resolution 960x720 -s <este arquivo> -- <pasta de saída>

## O agente inteiro carrega primeiro: o corpo sozinho depende dele.
const CUBE: PackedScene = preload("res://agents/agent_cube.tscn")
const AGENT: String = "res://agents/agent_%d/agent_%d.tscn"
const HERO: String = "res://heroes/models/meteoro.glb"
const BRUTE: String = "res://enemies/models/tanque.glb"

var _root: Node3D


func _initialize() -> void:
	_run()


func _run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	await _shoot(
		folder + "/turma.png", Vector3(0.0, 0.95, 4.2), Vector3(0.0, 0.66, 0.0), 40.0, _team
	)
	await _shoot(
		folder + "/cacada.png", Vector3(0.2, 1.0, 3.1), Vector3(-0.05, 0.62, 0.0), 42.0, _hunt
	)
	await _shoot(
		folder + "/heroi.png", Vector3(0.1, 1.0, 3.5), Vector3(0.15, 1.0, 0.0), 40.0, _hero
	)
	await _shoot(
		folder + "/dupla.png", Vector3(0.0, 0.8, 2.9), Vector3(0.0, 0.68, 0.0), 36.0, _pair
	)
	quit()


func _figure(
	body: String, at: Vector3, yaw: float, height: float, pose: StringName, pose_at: float
) -> StillFigure:
	var figure: StillFigure = StillFigure.new()
	figure.body = body
	figure.pose = pose
	figure.pose_at = pose_at
	figure.height = height
	figure.position = at
	figure.rotation.y = deg_to_rad(yaw - 180.0)
	_root.add_child(figure)
	return figure


func _agent(
	number: int, x: float, z: float, yaw: float, pose: StringName = &"idle", pose_at: float = 0.0
) -> void:
	_figure(AGENT % [number, number], Vector3(x, 0.0, z), yaw, 1.3, pose, pose_at)


func _team() -> void:
	for i: int in 5:
		_agent(i + 1, (i - 2) * 0.66, 0.12 * absf(i - 2.0), 180.0 - (i - 2) * 6.0)


func _hunt() -> void:
	var beast: StillFigure = _figure(BRUTE, Vector3(-0.2, 0.42, 0.25), 200.0, 1.7, &"idle", 0.0)
	beast.rotation_degrees = Vector3(-88.0, 78.0, 0.0)
	beast.position = Vector3(0.55, 0.34, 0.35)
	_agent(4, 0.42, -0.5, 190.0)
	_agent(3, -0.42, -0.45, 172.0)


func _hero() -> void:
	_figure(HERO, Vector3(-0.18, 0.0, 0.0), 180.0, 1.95, &"idle", 0.0)
	_agent(1, 0.98, -0.35, 205.0)


func _pair() -> void:
	_agent(2, -0.38, 0.0, 215.0, &"aim")
	_agent(1, 0.38, 0.0, 145.0, &"aim")


func _shoot(path: String, eye: Vector3, look: Vector3, lens: float, stage: Callable) -> void:
	_root = Node3D.new()
	get_root().add_child(_root)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.62, 0.61, 0.6)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	world.environment.ambient_light_energy = 0.75
	_root.add_child(world)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.54, 0.53)
	plane.material = mat
	floor_mesh.mesh = plane
	_root.add_child(floor_mesh)
	var key: SpotLight3D = SpotLight3D.new()
	key.position = Vector3(1.6, 2.6, 3.2)
	key.light_energy = 11.0
	key.spot_range = 9.0
	key.spot_angle = 50.0
	key.shadow_enabled = true
	_root.add_child(key)
	key.look_at_from_position(key.position, Vector3(0.0, 0.7, 0.0))
	var camera: Camera3D = Camera3D.new()
	camera.fov = lens
	_root.add_child(camera)
	camera.look_at_from_position(eye, look)
	camera.current = true
	stage.call()
	for i: int in 12:
		await process_frame
	get_root().get_texture().get_image().save_png(path)
	_root.free()
