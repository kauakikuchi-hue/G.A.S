class_name FinalFight
extends Node3D
## A sala do vilão: reféns, a chamada do 3, o herói e o holofote no fim. Até o herói chegar,
## a couraça do vilão segura quase tudo.

signal hero_arrived(data: HeroData)

## Quanto do dano passa pela couraça e a vida em que ela não cede mais.
const ARMOR: float = 0.3
const ARMOR_FLOOR: float = 0.45
const CIVILIANS: int = 3
const REWARD: int = 40

var director: BunkerDirector
var villain: EnemyBoss
var hero: Hero
var saved: int = 0

var _cell: Vector2i
var _call: HeroCall
var _civilians: Array[Civilian] = []
var _shield: MeshInstance3D
var _white: ColorRect


func setup(new_director: BunkerDirector, new_villain: EnemyBoss, cell: Vector2i) -> void:
	director = new_director
	villain = new_villain
	_cell = cell


func _ready() -> void:
	var corners: Array[Vector3] = [
		Vector3(-5.5, 0, -5.5), Vector3(5.5, 0, -5.5), Vector3(-5.5, 0, 5.5)
	]
	for i: int in CIVILIANS:
		var civilian: Civilian = Civilian.new().setup(director.squad, way_out(), i)
		civilian.position = PathGrid.current.free_spot(center(), center() + corners[i])
		civilian.rescued.connect(_on_rescued.bind(civilian))
		add_child(civilian)
		_civilians.append(civilian)
	var life: Damageable = villain.get_node("Damageable")
	life.damage_multiplier = ARMOR
	life.damaged.connect(_on_villain_hurt)
	_wear_shield()
	villain.woke.connect(_open_call)


func center() -> Vector3:
	return FloorMap.center_of(_cell)


## Porta por onde os reféns saem.
func way_out() -> Vector3:
	var next: Vector2i = director.plan.neighbors(_cell)[0]
	return center() + (FloorMap.center_of(next) - center()).normalized() * 7.4


func nearest_civilian(from: Vector3) -> Civilian:
	var best: Civilian = null
	for civilian: Civilian in _civilians:
		if not civilian.is_waiting():
			continue
		if (
			best == null
			or (from.distance_to(civilian.global_position) < from.distance_to(best.global_position))
		):
			best = civilian
	return best


func summon(data: HeroData) -> void:
	if hero:
		return
	hero = data.script_path.new() as Hero
	hero.setup(self, data)
	hero.position = PathGrid.current.free_spot(center(), center() + Shop.SCREEN_DOWN * 3.0)
	add_child(hero)
	if _call:
		_call.queue_free()
		_call = null
	var life: Damageable = villain.get_node("Damageable")
	life.damage_multiplier = 1.0
	_shield.queue_free()
	GasFx.ring(self, villain.global_position, 3.5, ShopStand.TECH)
	hero_arrived.emit(data)


## Clarão do meteoro.
func whiteout() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_white = ColorRect.new()
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_white)
	_white.create_tween().tween_property(_white, "color:a", 0.0, 1.2)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_shield) and is_instance_valid(villain):
		_shield.global_position = villain.global_position + Vector3.UP * 1.4
		_shield.rotation.y += 0.02


func _open_call() -> void:
	var best: int = 0 if director.has_water() else 1
	_call = HeroCall.new()
	_call.setup(director.squad, best)
	_call.position = PathGrid.current.free_spot(center(), center() - Shop.SCREEN_DOWN * 4.0)
	_call.called.connect(summon)
	add_child(_call)


## Com a couraça, ninguém derruba o vilão sozinho.
func _on_villain_hurt(_hit: AttackData, _dir: Vector3, _point: Vector3) -> void:
	var life: Damageable = villain.get_node("Damageable")
	if hero == null and life.health <= life.max_health * ARMOR_FLOOR:
		life.damage_multiplier = 0.0


func _on_rescued(civilian: Civilian) -> void:
	_civilians.erase(civilian)
	saved += 1
	Coin.drop(director, director.squad.player.global_position, REWARD, director.squad.player)


func _wear_shield() -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.9
	mesh.height = 3.8
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = GasFx.material(Color(ShopStand.TECH, 0.22))
	_shield = MeshInstance3D.new()
	_shield.mesh = mesh
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield)
