class_name HeroMeteor
extends Hero
## Resolve tudo: cai do céu em cima do mapa inteiro e acaba com o vilão, com a equipe e com a
## run. Antes, a cena em que o chamado o encontra em órbita.

## Quanto ele vem de lado, para a queda riscar a tela.
const SLANT: float = 11.0
## Raio da bola de fogo no tamanho 1, e o comprimento da cauda dela.
const BALL: float = 1.0
const TAIL: float = 7.5
const SHADOW: float = 34.0
## Quadros em que a bola ainda aparece depois do impacto, até o fogo cobrir a tela.
const SWELL: int = 9
## Quanto a câmera sai de cima dele na direção do meio do mapa.
const TO_MAP: float = 0.35
## Camada só dele, que o chão queimado não pinta.
const OWN_LAYER: int = 2

var _frame: int = 0
var _swell: int = 0
## Da órbita até o impacto, nada o desvia.
var _coming: bool = false
## Quadros desde o impacto; -1 antes dele.
var _since: int = -1
var _watched: Node3D = Node3D.new()
var _orbit: MeteorOrbit
var _comet: Node3D = Node3D.new()
var _diver: MeteorBody = MeteorBody.new()
var _fire: ShaderMaterial = ShaderMaterial.new()
var _light: OmniLight3D = OmniLight3D.new()
var _sky: MeteorSky = MeteorSky.new()
var _rush: AudioStreamPlayer = AudioStreamPlayer.new()
var _shadow: MeshInstance3D = MeshInstance3D.new()
var _shadow_mat: StandardMaterial3D = GasFx.material(Color(0.0, 0.0, 0.0, 0.0))


func _ready() -> void:
	super()
	# Sem ameaça grande ele nem sobe: pousa, reclama e vai embora.
	if not director.has_big_threat():
		return
	_drop_left = 0
	_coming = true
	_body.visible = false
	_body.position.y = 0.0
	_build_comet()
	_build_shadow()
	add_child(_sky)
	add_child(_watched)
	for node: Node in _body.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = OWN_LAYER
	Sfx.dress(_rush, &"meteor_fall")
	add_child(_rush)
	_orbit = MeteorOrbit.play(self, squad.player.tag)
	_orbit.finished.connect(_begin_fall)


func _begin_fall() -> void:
	_comet.visible = true
	_light.visible = true
	director.map.reveal(true)
	# O barulho acaba junto com a queda.
	_rush.play(maxf(_rush.stream.get_length() - data.fall_frames / 60.0, 0.0))
	var camera: IsoCamera = _camera()
	if camera:
		_watched.position = (_map_center() - global_position) * TO_MAP
		camera.follow(_watched)
		camera.pull_back = data.fall_view


func _is_busy() -> bool:
	return _coming


func _pick_prey() -> EnemyCube:
	return director.boss if _coming else super()


func _physics_process(delta: float) -> void:
	super(delta)
	if _since >= 0:
		_since += 1
		_show_ruins()
	if _swell == 0:
		return
	_swell -= 1
	_comet.scale *= 1.06
	_comet.visible = _swell > 0


## O vilão caiu antes do impacto: a equipe venceu a corrida e ele só pousa.
func celebrate() -> void:
	super()
	_give_up_fall()


func _finish_visit() -> void:
	_give_up_fall()
	super()


func _give_up_fall() -> void:
	_coming = false
	if _swell == 0 and _comet.visible:
		_comet.visible = false
		_light.visible = false
		_shadow.visible = false
		_rush.stop()
		_sky.heat = 0.0
		_body.visible = true
		director.map.reveal(false)
		var camera: IsoCamera = _camera()
		if camera:
			camera.pull_back = 1.0


func _act(_delta: float) -> void:
	# A cena da órbita ainda não acabou.
	if not _comet.visible:
		return
	_frame += 1
	var t: float = minf(float(_frame) / data.fall_frames, 1.0)
	_place(t)
	_sky.heat = smoothstep(0.0, 0.85, t)
	_sky.aim(global_position)
	_shadow.scale = Vector3.ONE * lerpf(0.12, 1.0, t)
	_shadow_mat.albedo_color.a = 0.6 * smoothstep(0.0, 0.7, t)
	if _frame % 10 == 0:
		_quake(0.1 + 0.3 * t)
	if _frame == data.fall_frames:
		_impact()


func _impact() -> void:
	_done = true
	_since = 0
	_coming = false
	_swell = SWELL
	_light.visible = false
	_shadow.visible = false
	_rush.stop()
	Sfx.once(self, &"meteor_hit", 2.0)
	_quake(1.0)
	_sky.strike()
	_sky.heat = 0.0
	for size: float in [9.0, 18.0, 30.0, 44.0]:
		GasFx.ring(get_parent(), global_position, size, data.color)
	var ruins: MeteorRuins = MeteorRuins.new()
	for cell: Vector2i in director.map.open_cells():
		ruins.rooms.append(FloorMap.center_of(cell))
	for agent: AgentCube in squad.members:
		ruins.bodies.append(agent.global_position)
	ruins.position = position
	get_parent().add_child(ruins)
	director.set_power(false)
	_kill_everyone()
	_body.visible = true
	_stage = Shop.SCREEN_DOWN
	_look(_stage, 1.0)
	# A fumaça abre com ele de joelho, punho no chão. Só depois ele se levanta e posa.
	_play("rise")
	if _anim:
		_anim.queue("cheer")
	var camera: IsoCamera = _camera()
	if camera:
		camera.follow(self)
		camera.pull_back = data.ruin_view


## De perto enquanto a fumaça sai. Com ele de pé, a câmera se afasta e mostra o resto do mapa.
func _show_ruins() -> void:
	if is_instance_valid(_sky):
		_sky.aim(global_position)
	var camera: IsoCamera = _camera()
	if camera and _since == data.ruin_hold:
		camera.follow(_watched)
		camera.pull_back = data.fall_view


## Sem perguntar de que lado cada um está. A equipe vai primeiro: com ela morta a missão já está
## perdida, e a morte do vilão não vale vitória. O jogador é o último dela, porque a cena de morte
## mostra quem caiu por último.
func _kill_everyone() -> void:
	squad.undertaker.let_go()
	for agent: AgentCube in squad.members:
		agent.damageable.crush(data.strike)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		(node as Damageable).crush(data.strike)
	if director.fight:
		director.fight.lose_hostages()


## Do alto e de lado até o chão, crescendo até a bola de fogo tomar a tela.
func _place(t: float) -> void:
	var left: float = 1.0 - t * t
	_comet.position = Vector3.UP * data.fall_height * left - Shop.SCREEN_RIGHT * SLANT * left
	_comet.scale = Vector3.ONE * lerpf(data.ball_radius.x, data.ball_radius.y, t * t * t)
	_fire.set_shader_parameter("time", _frame / 60.0)
	_diver.step(1.0 / 60.0)
	_light.position = _comet.position + Vector3.UP
	_light.light_energy = 1.5 + 9.0 * t * t


func _build_comet() -> void:
	add_child(_comet)
	_comet.visible = false
	var head: Vector3 = (Vector3.DOWN * data.fall_height + Shop.SCREEN_RIGHT * SLANT).normalized()
	var front: Vector3 = Shop.SCREEN_DOWN + Vector3.UP * 0.4
	front = (front - head * front.dot(head)).normalized()
	_comet.basis = Basis(head.cross(front), head, front)
	_diver.falling = true
	_comet.add_child(_diver)
	_diver.scale = Vector3.ONE * BALL * 1.5
	_diver.open_eyes(1.0, 2.0)
	_diver.burn(0.55)
	_fire.shader = MeteorBody.PLASMA
	_fire.set_shader_parameter("smoke", FxNoise.cloud())
	_fire.set_shader_parameter("power", 1.3)
	var ball: MeshInstance3D = MeshInstance3D.new()
	ball.mesh = MeteorBody.teardrop(BALL, TAIL)
	ball.material_override = _fire
	ball.position.y = BALL
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comet.add_child(ball)
	_light.light_color = Color(1.0, 0.3, 0.24)
	_light.omni_range = 44.0
	_light.visible = false
	add_child(_light)


## A sombra cobre o mapa inteiro, não só onde ele cai.
func _build_shadow() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = SHADOW
	disc.bottom_radius = SHADOW
	disc.height = 0.01
	disc.material = _shadow_mat
	_shadow.mesh = disc
	_shadow.position.y = 0.05
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


func _map_center() -> Vector3:
	var cells: Array[Vector2i] = director.map.open_cells()
	var sum: Vector3 = Vector3.ZERO
	for cell: Vector2i in cells:
		sum += FloorMap.center_of(cell)
	return sum / maxi(cells.size(), 1)


func _camera() -> IsoCamera:
	return get_viewport().get_camera_3d() as IsoCamera
