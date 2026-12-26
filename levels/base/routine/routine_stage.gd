class_name RoutineStage
extends Node3D
## O que se vê e se ouve dos acontecimentos: som no lugar certo, balão, respingo, poeira e a banda
## que para. Nada daqui volta para as regras.

const FAR: float = 13.0
const HUSHED_DB: float = -60.0
const SPEW: Color = Color(0.43, 0.42, 0.29)
const DUST: Color = Color(0.36, 0.32, 0.3, 0.6)
## Quanto o corpo de quem anda pode chegar perto da câmera do balcão, em metros.
const COUNTER_AWAY: float = 3.6

var _music: AudioStreamPlayer3D
var _loud: float = 0.0
var _quiet_left: float = 0.0
var _band: Array[Patron] = []
var _patrons: Array[Patron] = []


func setup(map: Node, patrons: Array[Patron]) -> RoutineStage:
	name = "Stage"
	# O balcão pausa o jogo e a música continua: ela não pode ficar muda com a loja aberta.
	process_mode = PROCESS_MODE_ALWAYS
	_music = map.get_node_or_null("Music") as AudioStreamPlayer3D
	if _music:
		_loud = _music.volume_db
	_patrons = patrons
	for who: Patron in patrons:
		if who.plays():
			_band.append(who)
	return self


func _process(delta: float) -> void:
	var is_paused: bool = get_tree().paused
	if not is_paused and _quiet_left > 0.0:
		_quiet_left -= delta
		if _quiet_left <= 0.0:
			_set_band(false)
	if _music:
		var wanted: float = HUSHED_DB if _quiet_left > 0.0 and not is_paused else _loud
		_music.volume_db = move_toward(_music.volume_db, wanted, 160.0 * delta)
	_clear_counter()


## A banda erra a nota e para. Volta sozinha depois.
func hush(seconds: float) -> void:
	if _quiet_left <= 0.0 and _music:
		sound(_music.global_position, &"base_band_stop", -9.0)
	_quiet_left = maxf(_quiet_left, seconds)
	_set_band(true)


func is_hushed() -> bool:
	return _quiet_left > 0.0


func sound(at: Vector3, kind: StringName, volume: float) -> void:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	Sfx.dress(player, kind, volume)
	player.unit_size = 3.0
	player.max_distance = FAR
	player.finished.connect(player.queue_free)
	add_child(player)
	player.global_position = at + Vector3.UP
	player.play()


func say(who: Patron, icon: StringName, seconds: float) -> void:
	for node: Node in get_children():
		if node is Balloon and (node as Balloon).is_over(who):
			node.queue_free()
	add_child(Balloon.new().setup(who, icon, seconds))


## O jato: gotas grandes em malha, esticadas pelo caminho, e pingos em volta.
func spew(who: Patron) -> void:
	var ahead: Vector3 = who.body_ahead()
	var mouth: Vector3 = who.bone_point("Head") + ahead * 0.16 + Vector3.UP * 0.02
	var way: Vector3 = (ahead * 0.55 + Vector3.DOWN * 0.5).normalized()
	_drops(mouth, way, 30, 0.034, 1.7)
	_drops(mouth, way, 14, 0.016, 2.3)


## Poeira que o tombo levanta: poucas nuvens rentes ao chão, que o ruído vai comendo.
func dust(at: Vector3) -> void:
	var puff: CPUParticles3D = _burst(at + Vector3.UP * 0.05, Vector3.UP, 14, null, 0.75)
	Puff.dress(puff, 0.24, DUST)
	puff.spread = 88.0
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(0.42, 0.02, 0.42)
	puff.explosiveness = 0.95
	puff.gravity = Vector3.UP * 0.12
	puff.initial_velocity_min = 0.9
	puff.initial_velocity_max = 1.7
	puff.damping_min = 1.4
	puff.damping_max = 2.0


func puddle(at: Vector3, wide: float, seed_at: float) -> Puddle:
	var spot: Puddle = Puddle.new().setup(wide, seed_at)
	add_child(spot)
	spot.global_position = Vector3(at.x, Puddle.LIFT, at.z)
	return spot


func give_mop(who: Patron) -> HeldMop:
	var mop: HeldMop = HeldMop.new().setup(who)
	add_child(mop)
	for node: Node in mop.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = HomeBase.PEOPLE
	return mop


func _drops(at: Vector3, way: Vector3, amount: int, size: float, fastest: float) -> void:
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = size
	drop.height = size * 2.0
	drop.radial_segments = 8
	drop.rings = 4
	drop.material = GasFx.material(SPEW)
	var spray: CPUParticles3D = _burst(at, way, amount, drop, 0.42)
	spray.explosiveness = 0.55
	spray.spread = 9.0
	spray.gravity = Vector3.DOWN * 6.0
	spray.initial_velocity_min = 1.0
	spray.initial_velocity_max = fastest


func _burst(at: Vector3, way: Vector3, amount: int, shape: Mesh, life: float) -> CPUParticles3D:
	var spray: CPUParticles3D = CPUParticles3D.new()
	spray.mesh = shape
	spray.amount = amount
	spray.lifetime = life
	spray.one_shot = true
	spray.direction = way
	spray.scale_amount_min = 0.6
	spray.scale_amount_max = 1.25
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.7))
	swell.add_point(Vector2(0.4, 1.0))
	swell.add_point(Vector2(1.0, 0.25 if shape else 1.0))
	spray.scale_amount_curve = swell
	spray.finished.connect(spray.queue_free)
	add_child(spray)
	spray.global_position = at
	spray.emitting = true
	return spray


func _set_band(quiet: bool) -> void:
	for who: Patron in _band:
		who.is_hushed = quiet


## No balcão a câmera desce até a altura do barman: quem passeia na frente dela some enquanto isso.
func _clear_counter() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var is_close: bool = camera and camera.projection == Camera3D.PROJECTION_PERSPECTIVE
	for who: Patron in _patrons:
		if not who.is_busy and not who.is_hidden:
			continue
		var blocks: bool = false
		if is_close:
			var at: Vector3 = camera.to_local(who.body_point() + Vector3.UP * 0.8)
			blocks = at.z > -COUNTER_AWAY and at.z < 0.8 and absf(at.x) < 3.0
		who.is_hidden = blocks and who.is_busy
