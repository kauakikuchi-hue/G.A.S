class_name LootCrate
extends Node3D
## Caixa do bunker: abre quando alguém da equipe chega perto. Dá dinheiro, balas para quem o
## jogador controla e, às vezes, vida para o mais ferido.

const REACH: float = 1.25
const HEAL: float = 45.0
const HEAL_CHANCE: float = 0.5

var money: int = 20
var heals: bool = false

var _squad: Squad
var _open: bool = false
var _lid: MeshInstance3D
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(squad: Squad, rng: RandomNumberGenerator, bonus: int) -> LootCrate:
	_squad = squad
	money = rng.randi_range(14, 26) + bonus
	heals = rng.randf() < HEAL_CHANCE
	return self


func _ready() -> void:
	_box(Vector3(0.9, 0.45, 0.6), 0.225, Color(0.2, 0.22, 0.22))
	_lid = _box(Vector3(0.96, 0.14, 0.66), 0.5, Color(0.32, 0.36, 0.35))
	var strip: MeshInstance3D = _box(Vector3(0.12, 0.5, 0.68), 0.27, Color.WHITE)
	strip.material_override = GasFx.material(Color(ShopStand.TECH if heals else Coin.COLOR, 0.95))
	_sfx.stream = SfxSynth.make_click()
	_sfx.pitch_scale = 0.5
	add_child(_sfx)


func is_open() -> bool:
	return _open


func _physics_process(_delta: float) -> void:
	if _open:
		return
	for agent: AgentCube in _squad.standing():
		var to: Vector3 = agent.global_position - global_position
		if Vector2(to.x, to.z).length() <= REACH:
			_open_for(agent)
			return


func _open_for(agent: AgentCube) -> void:
	_open = true
	_sfx.play()
	_lid.create_tween().tween_property(_lid, "rotation:x", -1.9, 0.18)
	Coin.drop(get_parent(), global_position, money, _squad.player)
	_squad.player.shot.refill_reserve()
	if heals:
		var worst: AgentCube = agent
		for other: AgentCube in _squad.standing():
			if _part(other) < _part(worst):
				worst = other
		worst.damageable.heal(HEAL)
		GasFx.ring(get_parent(), worst.global_position, 1.2, ShopStand.TECH)


func _part(agent: AgentCube) -> float:
	return agent.damageable.health / agent.damageable.max_health


func _box(size: Vector3, height: float, tint: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.7
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = height
	add_child(node)
	return node
