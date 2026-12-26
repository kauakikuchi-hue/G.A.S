extends GutTest
## Efeitos: shader e ruído, nunca bloco nem figura pronta, e o aliado não disputa a tela.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BINDER: PackedScene = preload("res://enemies/enemy_binder.tscn")
const SUPPORTER: PackedScene = preload("res://enemies/enemy_supporter.tscn")
const FX_FOLDERS: Array[String] = [
	"res://systems/fx",
	"res://systems/combat",
	"res://systems/combat/fx",
	"res://systems/gas",
	"res://heroes/meteor",
	"res://ui/kill_cam",
	"res://ui/kill_cam/gore",
]

var _room: Node3D
var _agent: AgentCube
var _enemy: EnemyCube


func before_each() -> void:
	_room = Node3D.new()
	add_child_autofree(_room)
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	_room.add_child(body)
	_agent = AGENT.instantiate()
	_agent.is_player = false
	_room.add_child(_agent)
	_agent.face_now(Vector3.FORWARD)
	_enemy = _add(CHASER, Vector3(0, 0, -1.3))
	_enemy.life.revive(10000.0)


func _add(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	_room.add_child(enemy)
	enemy.place_asleep(0.0)
	return enemy


func _count(kind: Variant) -> int:
	return _room.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, kind)).size()


func _is_flashing() -> bool:
	return (_enemy.get_node("Body/Mesh") as MeshInstance3D).material_overlay != null


func test_golpe_de_jogador_tem_impacto_e_clarao() -> void:
	# Olha no instante do acerto: com o PC carregado, a espera do teste volta quadros depois.
	var seen: Array = []
	_agent._attack.hit_landed.connect(
		func(_hit: Damageable) -> void: seen.append_array([_count(HitSpark), _is_flashing()])
	)
	watch_signals(_agent._attack._swipe)
	_agent._attack.request()
	await wait_for_signal(_agent._attack.hit_landed, 1.0)
	assert_eq(seen, [1, true])
	assert_signal_emitted(_agent._attack._swipe, "visibility_changed")


func test_golpe_de_aliado_so_levanta_poeira() -> void:
	_agent.driven = false
	_agent._attack.request()
	await wait_for_signal(_agent._attack.hit_landed, 1.0)
	assert_eq(_count(HitSpark), 0)
	assert_eq(_count(FxSprite), 1)
	assert_false(_is_flashing())
	assert_false(_enemy.hitstop.is_frozen())
	assert_false(_agent._attack._swipe.visible)
	assert_eq(_agent._attack._sfx_hit.volume_db, -4.0 + AgentAttack.ALLY_QUIET)
	assert_eq(
		_agent._attack._sfx_swing.volume_db, AgentAttack.SWING_VOLUME + AgentAttack.ALLY_QUIET
	)


func test_tiro_de_aliado_so_levanta_poeira() -> void:
	await wait_physics_frames(2)
	for driven: bool in [true, false]:
		_agent.driven = driven
		var hit: Dictionary = (_agent.get_node("Aim") as AgentAim).cast(Vector3.FORWARD, 10.0)
		_agent.shot._cooldown = 0
		_agent.shot._fire(Vector3.FORWARD, hit)
		assert_eq(_count(HitSpark), 1, "só o do jogador")
	assert_eq(_count(FxSprite), 1)


func test_nenhum_bloco_nos_efeitos() -> void:
	HitSpark.spawn(_room, Vector3.ZERO, Color.RED, 1.7)
	HitSpark.dust(_room, Vector3.ZERO)
	GasFx.ring(_room, Vector3.ZERO, 2.0)
	GasFx.implosion(_room, Vector3.ZERO, 2.0)
	GasFx.bolt(_room, Vector3.ZERO, Vector3.RIGHT * 3.0)
	_room.add_child(MuzzleFlash.lit(true))
	var looks: Array[Node] = []
	for node: Node in _room.get_children():
		if not node is CharacterBody3D and not node is StaticBody3D:
			looks.append(node)
			looks.append_array(node.find_children("*", "", true, false))
	var shooter: EnemyShooter = _add(SHOOTER, Vector3(20, 0, 0)) as EnemyShooter
	var binder: EnemyBinder = _add(BINDER, Vector3(25, 0, 0)) as EnemyBinder
	var supporter: EnemySupporter = _add(SUPPORTER, Vector3(30, 0, 0)) as EnemySupporter
	looks.append_array([_agent.shot._beam, _agent._attack._swipe, shooter._beam])
	looks.append_array(binder._tethers)
	looks.append_array(supporter._links)
	var seen: int = 0
	for node: Node in looks:
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is CPUParticles3D:
			mesh = (node as CPUParticles3D).mesh
		if mesh == null:
			continue
		seen += 1
		var solid: bool = mesh is BoxMesh or mesh is SphereMesh or mesh is TorusMesh
		assert_false(solid, str(node.name))
	assert_gt(seen, 12)


func test_efeitos_somem_sozinhos() -> void:
	# Acordado, ele bateria no agente e faria a própria faísca.
	_enemy.free()
	HitSpark.spawn(_room, Vector3.ZERO)
	HitSpark.dust(_room, Vector3.ZERO)
	GasFx.ring(_room, Vector3.ZERO, 2.0)
	GasFx.bolt(_room, Vector3.ZERO, Vector3.RIGHT)
	var before: int = _room.get_child_count()
	await wait_seconds(0.8)
	assert_eq(_room.get_child_count(), before - 4)


func test_rotulo_do_aliado_some_na_luta() -> void:
	var label: Label3D = _agent.get_node("Marker/Tag")
	await wait_process_frames(2)
	assert_true(label.visible)
	_agent.driven = false
	_agent.in_fight = true
	await wait_process_frames(2)
	assert_false(label.visible)
	_agent.in_fight = false
	await wait_process_frames(2)
	assert_true(label.visible)


## Regra do dono: efeito não é figura colada. Só o ruído, a gota de sangue (que é relevo, com
## volume e brilho) e o cenário da cena podem vir de arquivo.
func test_nenhum_efeito_usa_figura_pronta() -> void:
	var allowed: Array[String] = [
		"res://ui/kill_cam/gore/sangue.png",
		"res://ui/kill_cam/palco.jpg",
		"res://heroes/meteor/terra.jpg",
		"res://heroes/meteor/nuvens.jpg",
		"res://levels/surface/piso.jpg",
	]
	var find: RegEx = RegEx.create_from_string('res://[^"]+\\.(png|jpg|webp|svg)')
	var read: int = 0
	for folder: String in FX_FOLDERS:
		for file: String in DirAccess.get_files_at(folder):
			if not file.get_extension() in ["gd", "gdshader", "gdshaderinc", "tscn", "tres"]:
				continue
			read += 1
			for found: RegExMatch in find.search_all(
				FileAccess.get_file_as_string(folder.path_join(file))
			):
				assert_has(allowed, found.get_string(), file)
	assert_gt(read, 25)


func test_efeito_some_de_vez() -> void:
	var looks: Array[Shader] = [FxArt.SLASH, FxArt.BURST, FxArt.FLASH, FxArt.STREAK, FxArt.WAVE]
	looks.append_array([FxArt.PUFF, FxArt.GLINT, FxArt.FLARE, FxArt.BOLT])
	for look: Shader in looks:
		var node: MeshInstance3D = FxArt.card(look, Color.RED)
		autofree(node)
		FxArt.erode(node, 3.0)
		assert_eq(node.get_instance_shader_parameter(&"cut"), 1.0, look.resource_path)
		assert_not_null(FxArt.ink(look).get_shader_parameter(&"noise"), look.resource_path)
