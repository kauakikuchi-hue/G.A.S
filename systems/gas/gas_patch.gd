class_name GasPatch
extends Node3D
## Mancha de gás no chão. Fere quem pisa, menos quem a deixou. Com as reações do Rastro, também
## derruba quem corre por cima e pega fogo com um tiro.

const GROUP: StringName = &"gas_patches"
const FADE_FRAMES: int = 30
const ALPHA: float = 0.45
## Folga, em metros, entre onde o tiro bate e a beira da mancha.
const SPARK: float = 0.6
const SLIPPED: StringName = &"slipped_at"
## Quem escorregou fica este tempo sem escorregar de novo.
const DRY_FRAMES: int = 240
const FLAME: Shader = preload("res://systems/fx/flame.gdshader")
const FLAME_FRAMES: int = 26

static var _fire: ShaderMaterial

## Pavio: o golpe da explosão e quantos metros o fogo corre por quadro. Nulo = não acende.
var fuse: AttackData
var fuse_pace: float = 0.25
## Escorregão: quadros no chão e a velocidade a partir da qual se escorrega. 0 = não derruba.
var slip_frames: int = 0
var slip_pace: float = 0.0

var _owner_agent: AgentCube
var _attack: AttackData
var _left: int = 0
var _bite: int = 1
var _age: int = 0
var _mat: StandardMaterial3D = GasFx.material(Color(GasFx.COLOR, ALPHA))
## Próximo quadro de vida em que cada alvo pode apanhar de novo.
var _next_hit: Dictionary = {}
## Quadros até o fogo chegar aqui; -1 = apagada.
var _burns_in: int = -1
## Quem já levou uma explosão deste rastro; todas as manchas dividem a mesma lista.
var _blasted: Array[Damageable] = []
var _loud: bool = false


func setup(agent: AgentCube, attack: AttackData, life: int, bite_frames: int) -> void:
	_owner_agent = agent
	_attack = attack
	_left = life
	_bite = bite_frames


## Uma faísca neste ponto: se há rastro com pavio ali, ele acende inteiro.
static func light(tree: SceneTree, spot: Vector3, radius: float) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var patch: GasPatch = node as GasPatch
		if patch.fuse == null or patch.is_burning():
			continue
		var to: Vector3 = patch.global_position - spot
		if Vector2(to.x, to.z).length() <= radius + patch._attack.reach:
			patch._light_trail()
			return


func is_burning() -> bool:
	return _burns_in >= 0


func _ready() -> void:
	add_to_group(GROUP)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = _attack.reach
	disc.bottom_radius = _attack.reach
	disc.height = 0.04
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = disc
	node.material_override = _mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = 0.04
	add_child(node)


func _physics_process(_delta: float) -> void:
	if is_burning():
		_burn()
		return
	_left -= 1
	_age += 1
	if _left <= 0 or not is_instance_valid(_owner_agent):
		queue_free()
		return
	_mat.albedo_color.a = ALPHA * minf(float(_left) / FADE_FRAMES, 1.0)
	_shine()
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit() or target.body() == _owner_agent:
			continue
		if not _touches(target, _attack.reach):
			continue
		var next: int = _next_hit.get(target, _left)
		if _left <= next:
			_next_hit[target] = _left - _bite
			var point: Vector3 = target.body().global_position + Vector3.UP * 0.2
			target.take_hit(_attack, Vector3.ZERO, point, 1.0, _owner_agent)
		if slip_frames > 0:
			_trip(target.body() as EnemyCube)


func _touches(target: Damageable, reach: float) -> bool:
	var far: float = global_position.distance_to(target.body().global_position)
	return far <= reach + target.extra_radius


## Um lampejo de vez em quando diz que este rastro tem algo a mais.
func _shine() -> void:
	if _age % 45 != 5 or (fuse == null and slip_frames == 0):
		return
	var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, FxArt.dice.randf() * TAU) * 0.5
	var at: Vector3 = global_position + out + Vector3.UP * 0.15
	var up: Vector3 = Vector3.UP * (0.9 if fuse else 0.0)
	FxDrift.throw(self, FxArt.GLINT, ReactionFx.PALE, at, up, Vector3.ONE * 0.5, 0.5)


## Mutante correndo por cima: os pés vão e o corpo cai.
func _trip(enemy: EnemyCube) -> void:
	if enemy == null or not enemy.is_alive():
		return
	var run: Vector3 = Vector3(enemy.velocity.x, 0.0, enemy.velocity.z)
	var last: int = enemy.get_meta(SLIPPED, -DRY_FRAMES)
	if run.length() < slip_pace or SimClock.now() - last < DRY_FRAMES:
		return
	enemy.set_meta(SLIPPED, SimClock.now())
	GasReaction.knock_down(enemy.life, run, slip_frames)
	var world: Node = get_parent()
	var feet: Vector3 = enemy.global_position + Vector3.UP * 0.25
	for i: int in 9:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9.0)
		var from: Vector3 = feet + out * 0.3
		var tip: Vector3 = feet + out * 1.5 + Vector3.UP * (0.5 + 0.3 * (i % 2))
		ReactionFx.stroke(world, tip, from, ReactionFx.HOT, 0.4, 0.45)
	ReactionFx.smoke(world, feet, 6, 2.4, 0.6)
	Sfx.once(world, &"base_fall", -2.0)


## O fogo sai daqui e corre pelas manchas do mesmo dono, por ordem de distância.
func _light_trail() -> void:
	Sfx.once(get_parent(), &"base_steam", -4.0)
	var step: int = 0
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var patch: GasPatch = node as GasPatch
		if patch.fuse == null or patch.is_burning() or patch._owner_agent != _owner_agent:
			continue
		var far: float = global_position.distance_to(patch.global_position)
		patch._burns_in = int(far / fuse_pace)
		patch._blasted = _blasted
		patch._loud = step % 3 == 0
		step += 1


func _burn() -> void:
	_burns_in -= 1
	if _burns_in > 0:
		return
	_explode()
	queue_free()


func _explode() -> void:
	var world: Node = get_parent()
	var middle: Vector3 = global_position + Vector3.UP * 0.4
	for i: int in 3:
		_raise_flame(global_position + Vector3.RIGHT.rotated(Vector3.UP, i * 2.1 + _age) * 0.45)
	ReactionFx.burst(world, middle, ReactionFx.HOT, 2.0)
	ReactionFx.smoke(world, middle, 4, 2.0, 0.9)
	if _loud:
		Sfx.once(world, &"blast", -9.0)
		if is_instance_valid(_owner_agent) and _owner_agent.get_camera():
			_owner_agent.get_camera().add_trauma(fuse.shake_trauma, Vector3.ZERO)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit() or target.body() == _owner_agent:
			continue
		if _blasted.has(target) or not _touches(target, fuse.reach):
			continue
		_blasted.append(target)
		var way: Vector3 = target.body().global_position - global_position
		way.y = 0.0
		var from: Node3D = _owner_agent if is_instance_valid(_owner_agent) else null
		var at: Vector3 = target.body().global_position + Vector3.UP * 0.4
		target.take_hit(fuse, way.normalized(), at, 1.0, from)


## Labareda roxa que sobe e apaga onde a mancha estava.
func _raise_flame(at: Vector3) -> void:
	if _fire == null:
		_fire = ShaderMaterial.new()
		_fire.shader = FLAME
		_fire.set_shader_parameter(&"noise", FxNoise.swell())
		_fire.set_shader_parameter(&"core", Color(1.0, 0.88, 1.0))
		_fire.set_shader_parameter(&"body", ReactionFx.HOT)
		_fire.set_shader_parameter(&"rim", Color(0.32, 0.05, 0.5))
	var flame: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.2, 2.0)
	quad.center_offset = Vector3(0.0, 1.0, 0.0)
	flame.mesh = quad
	flame.material_override = _fire
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter(&"seed", FxArt.dice.randf())
	get_parent().add_child(flame)
	flame.global_position = at
	var burn: Callable = func(t: float) -> void:
		flame.set_instance_shader_parameter(&"strength", sin(PI * minf(t * 1.1 + 0.15, 1.0)))
	var tween: Tween = flame.create_tween()
	tween.tween_method(burn, 0.0, 1.0, FLAME_FRAMES / 60.0)
	tween.tween_callback(flame.queue_free)
