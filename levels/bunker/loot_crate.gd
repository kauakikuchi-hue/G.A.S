class_name LootCrate
extends Node3D
## Caixa do bunker: abre quando alguém da equipe chega perto. Dá dinheiro, balas para quem o
## jogador controla e, às vezes, vida para o mais ferido.

const BOX: PackedScene = preload("res://levels/bunker/pieces/bau.glb")
const LID: PackedScene = preload("res://levels/bunker/pieces/bau_tampa.glb")
## A dobradiça da tampa, atrás.
const HINGE: Vector3 = Vector3(0.0, 0.43, -0.3)
const REACH: float = 1.25
const HEAL: float = 45.0
const HEAL_CHANCE: float = 0.5

var money: int = 20
var heals: bool = false

var _squad: Squad
var _open: bool = false
var _lid: Node3D = LID.instantiate()
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(squad: Squad, rng: RandomNumberGenerator, bonus: int) -> LootCrate:
	_squad = squad
	money = rng.randi_range(14, 26) + bonus
	heals = rng.randf() < HEAL_CHANCE
	return self


func _ready() -> void:
	add_child(BOX.instantiate())
	_lid.position = HINGE
	add_child(_lid)
	# A luz da frente diz se tem remédio dentro.
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.44, 0.07, 0.02)
	bar.material = GasFx.material(Color(GasFx.TECH if heals else Coin.COLOR, 0.95))
	var light: MeshInstance3D = MeshInstance3D.new()
	light.mesh = bar
	light.position = Vector3(0.0, 0.19, 0.3)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(light)
	Sfx.dress(_sfx, &"crate")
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
	_lid.create_tween().tween_property(_lid, "rotation:x", -1.9, 0.22).set_trans(Tween.TRANS_BACK)
	Coin.drop(get_parent(), global_position, money, _squad.player)
	_squad.player.shot.refill_reserve()
	if heals:
		var worst: AgentCube = agent
		for other: AgentCube in _squad.standing():
			if _part(other) < _part(worst):
				worst = other
		worst.damageable.heal(HEAL)
		GasFx.ring(get_parent(), worst.global_position, 1.2, GasFx.TECH)


func _part(agent: AgentCube) -> float:
	return agent.damageable.health / agent.damageable.max_health
