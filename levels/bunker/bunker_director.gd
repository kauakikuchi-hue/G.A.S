class_name BunkerDirector
extends Node3D
## A missão do bunker: três andares sorteados, inimigos que dormem até a equipe chegar,
## contratempos do vilão, módulos de equipe e o capanga que guarda cada saída.

signal announced(text: String)
signal floor_started(map: FloorMap)

enum Stage { EXPLORE, GATE, SHOP, LEAVING }

const ENEMIES: Dictionary[String, PackedScene] = {
	"p": preload("res://enemies/enemy_cube.tscn"),
	"i": preload("res://enemies/enemy_charger.tscn"),
	"a": preload("res://enemies/enemy_shooter.tscn"),
	"c": preload("res://enemies/enemy_binder.tscn"),
	"b": preload("res://enemies/enemy_brute.tscn"),
	"d": preload("res://enemies/enemy_devourer.tscn"),
	"s": preload("res://enemies/enemy_supporter.tscn"),
	"e": preload("res://enemies/enemy_stalker.tscn"),
}
## Salas abertas antes de o vilão agir.
const MISHAP_AFTER: int = 3
const RAISED_HEALTH: float = 0.5
const HEAVY_DOOR_FRAMES: float = 420.0
const GATE_VISITORS: int = 4
## Lanterna de cada agente no escuro, em metros; com visão noturna, a maior.
const LAMP: float = 7.5
const NIGHT_LAMP: float = 16.0
## Vida que a parada no elevador devolve.
const REST_HEAL: float = 60.0
const SPOTLIGHT_FRAMES: int = 260
## Da queda do último agente até a kill cam.
const FALL_FRAMES: int = 60
const LEAVE_FRAMES: int = 100
## Do meio da sala até onde a porta fechando já não encosta em ninguém.
const DOORSTEP: float = 7.0
const ALARM_COLOR: Color = Color(0.95, 0.2, 0.15)

@export var player_path: NodePath
@export var shop_path: NodePath
@export var squad_path: NodePath
@export var floors: Array[FloorData] = []

var map: FloorMap
var plan: FloorPlan
var floor_index: int = -1
var stage: Stage = Stage.EXPLORE
var won: bool = false
var rng: RandomNumberGenerator = SimClock.dice()
var code: Array[int] = [1, 1, 1]
var boss: EnemyCube
var fight: FinalFight
var mishaps: Array[Mishap] = []

var _home: Dictionary[EnemyCube, Vector2i] = {}
var _cell: Vector2i = Vector2i(-9, -9)
var _opened: int = 0
var _devoured: bool = false
var _leave_left: int = 0
var _offset: int = 0
var _grade: GradeData
## Sala lacrada com a equipe dentro.
var _shut: Vector2i = Vector2i(-9, -9)
var _power: bool = true
var _lamps: Array[OmniLight3D] = []
var _last_blow: AttackData.Death = AttackData.Death.BITE
var _show: KillCam
var _show_left: int = 0
var _score: Score = Score.new()
var _fade: ColorRect = ColorRect.new()

@onready var squad: Squad = get_node(squad_path)
@onready var _player: AgentCube = get_node(player_path)
@onready var _shop: Shop = get_node(shop_path)
@onready var _sun: DirectionalLight3D = $"../Sun"
@onready var _air: Environment = ($"../WorldEnvironment" as WorldEnvironment).environment


func _ready() -> void:
	_make_fade()
	add_child(_score)
	_add_menu()
	Session.restore(_player)
	_grade = GradeTable.load_table().of_tag(_player.tag)
	_offset = _grade.wave_offset
	floors = MissionData.for_letter(_grade.letter).floors
	squad.assemble(_player)
	squad.wiped.connect(_fail)
	squad.control_changed.connect(_on_control_changed)
	for agent: AgentCube in squad.members:
		_add_lamp(agent)
		agent.damageable.damaged.connect(_remember_blow)
		agent.damageable.toughness = _grade.damage_taken
	start_floor(clampi(Session.first_floor, 0, floors.size() - 1))
	Session.first_floor = 0


## Troca de andar: monta o novo e leva a equipe para a entrada dele.
func start_floor(index: int) -> void:
	if map:
		map.queue_free()
	for enemy: EnemyCube in _home:
		if is_instance_valid(enemy):
			enemy.queue_free()
	for mishap: Mishap in mishaps:
		mishap.queue_free()
	_home.clear()
	mishaps.clear()
	squad.duties.clear()
	floor_index = index
	stage = Stage.EXPLORE
	boss = null
	_opened = 0
	_shut = Vector2i(-9, -9)
	_devoured = false
	_cell = Vector2i(-9, -9)
	var data: FloorData = floors[index]
	_draw_plan(data)
	map = FloorMap.new()
	map.name = "Floor%d" % (index + 1)
	add_child(map)
	map.build(plan, data)
	map.set_water(0.02 if data.wet else 0.0)
	map.room_opened.connect(_on_room_opened)
	_power = true
	_set_light()
	_place_squad()
	_furnish()
	map.open_room(plan.start)
	_follow_team()
	_score.set_floor(data.ambience)
	announced.emit.call_deferred(data.display_name)
	floor_started.emit(map)


func _add_menu() -> void:
	var menu: GameMenu = GameMenu.new()
	menu.in_mission = true
	menu.quit_mission.connect(_give_up)
	add_child(menu)


## Desistir conta como perder. No online, a ordem do host vale para todas as máquinas.
func _give_up() -> void:
	if Online.on():
		Online.tap(&"give_up")
	else:
		_fail()


func data_now() -> FloorData:
	return floors[floor_index]


## Loja aberta, saindo ou lutando com o chefe: o vilão espera.
func is_resting() -> bool:
	return stage != Stage.EXPLORE or _boss_awake()


## Água no chão: parada ou do alagamento.
func has_water() -> bool:
	if data_now().wet:
		return true
	for mishap: Mishap in mishaps:
		if mishap is MishapFlood and mishap.is_running():
			return true
	return false


func alive_count() -> int:
	return _home.size()


func awake_count() -> int:
	var total: int = 0
	for enemy: EnemyCube in _home:
		total += int(not enemy.asleep)
	return total


## Luz do andar inteiro. Sem ela, cada agente só tem a lanterna.
func set_power(on: bool) -> void:
	_power = on
	_set_light()


## Piscar vermelho da sirene, de 0 a 1.
func set_alarm(strength: float) -> void:
	if _power:
		_sun.light_color = data_now().sun.lerp(ALARM_COLOR, strength * 0.7)


## Chega gente pela sala aberta mais perto, nunca em cima da equipe.
func call_reinforcements(count: int) -> void:
	var here: Vector2i = FloorMap.cell_of(squad.player.global_position)
	var from: Vector2i = here
	for next: Vector2i in plan.neighbors(here):
		if map.is_open(next) and next != plan.exit:
			from = next
	var spots: Array[Vector3] = map.spots(from, "e")
	if from == here or spots.is_empty():
		spots = _far_corners(from)
	for i: int in count:
		var letter: String = "i" if i % 3 == 2 else "p"
		_spawn(letter, from, spots[i % spots.size()], false)


func _draw_plan(data: FloorData) -> void:
	var kinds: Array[GDScript] = [
		MishapBlackout, MishapAlarm, MishapFlood, MishapLocked, MishapGasLeak, MishapCollapse
	]
	var picked: Array[GDScript] = []
	while picked.size() < data.mishaps:
		picked.append(kinds.pop_at(rng.randi_range(0, kinds.size() - 1)))
	var features: Array[StringName] = []
	if data.gate == "senha":
		features.append_array(Clue.FEATURES)
	var locked: bool = picked.has(MishapLocked)
	for i: int in picked.size():
		if picked[i] != MishapLocked and picked[i] != MishapCollapse:
			features.append(StringName("station%d" % i))
	features.append_array(data.modules)
	plan = FloorPlan.make(rng, data.room_count, features, locked)
	for i: int in picked.size():
		var mishap: Mishap = picked[i].new()
		mishap.setup(self, plan.room_with(StringName("station%d" % i)))
		mishaps.append(mishap)
		add_child(mishap)


## Pistas, módulos e caixas nas salas.
func _furnish() -> void:
	for i: int in 3:
		code[i] = rng.randi_range(2, CodePanel.MAX_DIGIT)
		var room: FloorRoom = plan.room_with(Clue.FEATURES[i])
		if room == null:
			continue
		var clue: Clue = Clue.make(i as Clue.Kind, code[i])
		map.room_node(room.cell).add_child(clue)
		clue.global_position = map.spots(room.cell, "s")[0]
		if i == Clue.Kind.MARKS:
			var corner: Vector3 = FloorMap.center_of(room.cell)
			clue.global_position = corner + Vector3(-4.6, 0.0, 1.03 - FloorMap.CELL * 0.5)
	for room: FloorRoom in plan.rooms.values():
		for spot: Vector3 in map.spots(room.cell, "L"):
			_add_crate(room.cell, spot)
		if room.feature == &"wounded":
			var hurt: ModuleWounded = ModuleWounded.new()
			hurt.setup(self)
			_place(hurt, room.cell)
		elif room.feature == &"watch":
			var watch: ModuleWatch = ModuleWatch.new()
			watch.setup(self)
			_place(watch, room.cell)
		elif room.feature == &"dark":
			var dark: ModuleDark = ModuleDark.new()
			dark.setup(self, room.cell)
			_place(dark, room.cell)
			for side: float in [-1.0, 1.0]:
				_add_crate(room.cell, map.spots(room.cell, "s")[0] + Vector3(side * 2.0, 0.0, 0.0))
		elif room.feature == &"lasers":
			var lasers: ModuleLasers = ModuleLasers.new()
			lasers.setup(self, room.cell)
			_place(lasers, room.cell)
			for side: float in [-0.8, 0.8]:
				_add_crate(room.cell, map.spots(room.cell, "s")[0] + Vector3(side, 0.0, 0.0))
		elif room.feature == &"vault":
			var vault: ModuleVault = ModuleVault.new()
			vault.setup(self)
			_place(vault, room.cell)
		elif room.feature == &"toxic":
			var toxic: ModuleToxic = ModuleToxic.new()
			toxic.setup(self, room.cell)
			_place(toxic, room.cell)
	for mishap: Mishap in mishaps:
		if mishap is MishapLocked:
			mishap.begin()


func _place(node: Node3D, cell: Vector2i) -> void:
	node.position = map.spots(cell, "s")[0]
	map.room_node(cell).add_child(node)


func _add_crate(cell: Vector2i, spot: Vector3) -> void:
	var crate: LootCrate = LootCrate.new().setup(squad, rng, floor_index * 8)
	crate.position = spot
	map.room_node(cell).add_child(crate)


func _on_room_opened(cell: Vector2i) -> void:
	_opened += 1
	if _player.camera:
		_player.camera.focus_used = false
	if cell == plan.exit:
		_place_boss()
	elif cell != plan.start:
		_fill_room(plan.rooms[cell])
	if _opened == MISHAP_AFTER + 1:
		for mishap: Mishap in mishaps:
			if not mishap.is_running() and not mishap is MishapLocked:
				mishap.begin()
	_cell = Vector2i(-9, -9)


## Quanto mais fundo a sala e maior o grau, mais difícil o grupo.
func _fill_room(room: FloorRoom) -> void:
	var data: FloorData = data_now()
	var deepest: float = maxf(plan.rooms[plan.exit].depth, 1.0)
	var last: int = data.groups.size() - 1
	var level: int = roundi(minf(room.depth / deepest, 1.0) * (last - 2)) + _offset / 2
	level += rng.randi_range(-1, 1)
	var group: String = data.groups[clampi(level, 0, last)]
	var spots: Array[Vector3] = map.spots(room.cell, "e")
	for i: int in group.length():
		var letter: String = group[i]
		if letter == "d":
			letter = "b" if _devoured else "d"
			_devoured = true
		var around: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (i / spots.size()) * 1.2
		var spot: Vector3 = spots[i % spots.size()]
		var enemy: EnemyCube = _spawn(
			letter, room.cell, map.grid.free_spot(spot, spot + around), true
		)
		if i == 0 and room.feature == &"key":
			var card: KeyCard = KeyCard.new().setup(squad, enemy)
			add_child(card)
			card.taken.connect(_on_key_taken)


func _spawn(letter: String, cell: Vector2i, spot: Vector3, sleeps: bool) -> EnemyCube:
	return _enlist(ENEMIES[letter].instantiate() as EnemyCube, cell, spot, sleeps)


func _enlist(enemy: EnemyCube, cell: Vector2i, spot: Vector3, sleeps: bool) -> EnemyCube:
	enemy.position = spot
	add_child(enemy)
	enemy.start_with_attack(_home.size())
	if sleeps:
		enemy.place_asleep(rng.randf() * TAU)
		enemy.woke.connect(_wake_room.bind(cell))
	_home[enemy] = cell
	if enemy is EnemySupporter:
		(enemy as EnemySupporter).raised.connect(_on_raised.bind(cell))
	var life: Damageable = enemy.get_node("Damageable")
	life.revive(life.max_health * _grade.enemy_power)
	life.died.connect(_on_enemy_died.bind(enemy))
	return enemy


## O Suporte refez um mutante: volta com meia vida e sem dinheiro.
func _on_raised(scene: PackedScene, spot: Vector3, cell: Vector2i) -> void:
	var enemy: EnemyCube = scene.instantiate() as EnemyCube
	enemy.stats = enemy.stats.duplicate() as EnemyStats
	enemy.stats.money = 0
	_enlist(enemy, cell, spot, false)
	enemy.life.health *= RAISED_HEALTH


func _wake_room(cell: Vector2i) -> void:
	for enemy: EnemyCube in _home:
		if _home[enemy] == cell:
			enemy.wake()


func _place_boss() -> void:
	var data: FloorData = data_now()
	boss = data.boss.instantiate() as EnemyCube
	_enlist(boss, plan.exit, map.spots(plan.exit, "s")[0], true)
	boss.woke.connect(_begin_boss)
	if data.gate == "heroi":
		fight = FinalFight.new()
		fight.setup(self, boss as EnemyBoss, plan.exit)
		fight.hero_arrived.connect(_on_hero_arrived)
		add_child(fight)


## O capanga viu a equipe: a sala fecha com todos dentro.
func _begin_boss() -> void:
	_shut_in(plan.exit)


## Fecha as portas da sala com a equipe inteira dentro.
func _shut_in(cell: Vector2i) -> void:
	map.seal_room(cell, true)
	var gate: Vector3 = _inside(cell)
	var middle: Vector3 = FloorMap.center_of(cell)
	for agent: AgentCube in squad.members:
		if squad.is_lost(agent):
			continue
		if FloorMap.cell_of(agent.global_position) == cell:
			# Quem está no vão dá um passo para dentro, senão a porta o empurra para fora.
			var from: Vector3 = agent.global_position - middle
			agent.global_position.x = middle.x + clampf(from.x, -DOORSTEP, DOORSTEP)
			agent.global_position.z = middle.z + clampf(from.z, -DOORSTEP, DOORSTEP)
			continue
		agent.global_position = gate + Vector3(rng.randf() - 0.5, 0.0, rng.randf() - 0.5) * 2.0


func _inside(cell: Vector2i) -> Vector3:
	var middle: Vector3 = FloorMap.center_of(cell)
	var from: Vector3 = FloorMap.center_of(plan.neighbors(cell)[0])
	for next: Vector2i in plan.neighbors(cell):
		if map.is_open(next):
			from = FloorMap.center_of(next)
	return middle + (from - middle).normalized() * 5.5


func _boss_awake() -> bool:
	return is_instance_valid(boss) and boss.is_alive() and not boss.asleep


func _on_enemy_died(enemy: EnemyCube) -> void:
	var cell: Vector2i = _home.get(enemy, _cell)
	_home.erase(enemy)
	if stage == Stage.LEAVING:
		return
	Coin.drop(self, enemy.global_position, enemy.stats.money, squad.player)
	if enemy == boss:
		_on_boss_down()
	elif not _home.values().has(cell):
		if cell == _shut:
			map.seal_room(cell, false)
			_shut = Vector2i(-9, -9)
		_clear_room()


func _clear_room() -> void:
	squad.rest(data_now().heal_on_clear)
	get_tree().call_group(Coin.GROUP, "rush")
	squad.control.leave_fallen()


func _on_boss_down() -> void:
	for enemy: EnemyCube in _home.keys():
		if _home[enemy] == plan.exit:
			enemy.queue_free()
			_home.erase(enemy)
	map.seal_room(plan.exit, false)
	_clear_room()
	stage = Stage.GATE
	for mishap: Mishap in mishaps:
		mishap.finish()
	match data_now().gate:
		"senha":
			var panel: CodePanel = CodePanel.new()
			_place(panel, plan.exit)
			panel.setup(squad, code)
			panel.solved.connect(_open_shop)
		"porta":
			var lift: Station = Station.new().setup(squad, 4, HEAVY_DOOR_FRAMES)
			_place(lift, plan.exit)
			lift.done.connect(_open_shop)
			call_reinforcements(GATE_VISITORS)
		_:
			_win()


func _on_key_taken() -> void:
	for mishap: Mishap in mishaps:
		if mishap is MishapLocked:
			mishap.finish()


## O elevador abriu: compras antes de descer.
func _open_shop() -> void:
	stage = Stage.SHOP
	squad.rest(REST_HEAL)
	_shop.global_position = FloorMap.center_of(plan.exit)
	_shop.open(squad.player, "DESCER", squad.standing())


func _on_hero_arrived(data: HeroData) -> void:
	announced.emit(data.display_name.to_upper() + "!")


## O herói fica com o holofote; quem fez o trabalho sai pelos fundos.
func _win() -> void:
	won = true
	_leave_left = LEAVE_FRAMES
	if fight and fight.hero:
		_leave_left = SPOTLIGHT_FRAMES
		fight.hero.celebrate()
		if _player.camera:
			squad.player.camera.follow(fight.hero)
		announced.emit("%s SALVOU O DIA" % fight.hero.data.display_name.to_upper())
	stage = Stage.LEAVING


func _fail() -> void:
	if stage == Stage.LEAVING:
		return
	won = false
	_shop.close()
	_leave_left = LEAVE_FRAMES + FALL_FRAMES
	_show_left = KillCam.FRAMES if Online.on() else 0
	stage = Stage.LEAVING


func _remember_blow(attack: AttackData, _dir: Vector3, _point: Vector3) -> void:
	_last_blow = attack.death


func _physics_process(_delta: float) -> void:
	if Pilot.main().is_fed() and Pilot.main().just_pressed(&"give_up"):
		_fail()
	var team: Array[AgentCube] = squad.standing()
	map.cut_walls(squad.party.people())
	if SimClock.now() % 4 == 0:
		map.watch_doors(team)
	_follow_team()
	match stage:
		Stage.SHOP:
			if not _shop.is_open():
				start_floor(floor_index + 1)
				_fade_in()
		Stage.LEAVING:
			if is_instance_valid(_show):
				return
			# No online a espera é igual para todos, mesmo para quem desligou a cena.
			if _show_left > 0 and _leave_left == LEAVE_FRAMES:
				_show_left -= 1
				return
			_leave_left -= 1
			if _leave_left == LEAVE_FRAMES and not won and GameSettings.value("kill_cam"):
				_show = KillCam.play(self, _last_blow)
			_fade.color.a = 1.0 - clampf(_leave_left / 40.0, 0.0, 1.0)
			if _leave_left == 0:
				squad.control.leave_fallen()
				Session.leave_mission(
					get_parent(), squad.player, squad, won, fight.saved if fight else 0
				)


## Desliga as salas longe e os inimigos que ficaram nelas.
func _follow_team() -> void:
	var cell: Vector2i = FloorMap.cell_of(squad.player.global_position)
	var moved: bool = cell != _cell
	if moved:
		_cell = cell
		map.focus(cell)
		_try_seal(cell)
	if not moved and SimClock.now() % 15 != 0:
		return
	_open_if_empty()
	_score.mood = _mood()
	for enemy: EnemyCube in _home:
		var at: Vector2i = FloorMap.cell_of(enemy.global_position)
		var near: bool = (at - cell).length_squared() <= 2
		enemy.visible = near
		enemy.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


func _mood() -> Score.Mood:
	if stage != Stage.EXPLORE:
		return Score.Mood.EXPLORE
	if fight or (is_instance_valid(boss) and boss.is_alive() and not boss.asleep):
		return Score.Mood.FINAL
	return Score.Mood.FIGHT if awake_count() > 0 else Score.Mood.EXPLORE


## Sala lacrada: fecha quando o jogador entra e só abre com todos os inimigos no chão.
func _try_seal(cell: Vector2i) -> void:
	if not plan.rooms.has(cell) or plan.rooms[cell].feature != &"sealed":
		return
	if stage != Stage.EXPLORE or not _home.values().has(cell):
		return
	plan.rooms[cell].feature = &""
	_shut = cell
	_shut_in(cell)
	# Quem saiu perseguindo a equipe volta: a sala só abre com eles no chão.
	var spots: Array[Vector3] = map.spots(cell, "e")
	for enemy: EnemyCube in _home:
		if _home[enemy] == cell and FloorMap.cell_of(enemy.global_position) != cell:
			enemy.global_position = spots[rng.randi_range(0, spots.size() - 1)]
	_wake_room(cell)


## Garantia: a sala lacrada só segue fechada com inimigo e agente de pé lá dentro.
func _open_if_empty() -> void:
	if not plan.rooms.has(_shut):
		return
	var here: Array[AgentCube] = squad.standing().filter(
		func(agent: AgentCube) -> bool: return FloorMap.cell_of(agent.global_position) == _shut
	)
	for enemy: EnemyCube in _home:
		if here and FloorMap.cell_of(enemy.global_position) == _shut:
			return
	map.seal_room(_shut, false)
	_shut = Vector2i(-9, -9)


func _place_squad() -> void:
	var middle: Vector3 = FloorMap.center_of(plan.start)
	var player: AgentCube = squad.player
	if player.camera:
		player.camera.global_position += middle - player.global_position
	var slot: int = 0
	for agent: AgentCube in squad.members:
		agent.velocity = Vector3.ZERO
		agent.ground_speed = 1.0
		if agent == player:
			agent.global_position = middle
			continue
		if squad.is_lost(agent):
			agent.visible = false
		agent.global_position = middle + Vector3.BACK.rotated(Vector3.UP, slot * TAU / 4.0) * 2.0
		slot += 1


func _far_corners(cell: Vector2i) -> Array[Vector3]:
	var middle: Vector3 = FloorMap.center_of(cell)
	var here: Vector3 = squad.player.global_position
	var corners: Array[Vector3] = []
	for x: float in [-5.0, 5.0]:
		for z: float in [-5.0, 5.0]:
			corners.append(map.grid.free_spot(middle, middle + Vector3(x, 0.0, z)))
	corners.sort_custom(
		func(a: Vector3, b: Vector3) -> bool:
			return a.distance_squared_to(here) > b.distance_squared_to(here)
	)
	return corners.slice(0, 2)


func _set_light() -> void:
	var data: FloorData = data_now()
	_air.ambient_light_color = data.ambient
	_air.ambient_light_energy = data.ambient_energy if _power else 0.07
	_sun.light_color = data.sun
	_sun.light_energy = data.sun_energy if _power else 0.03
	for lamp: OmniLight3D in _lamps:
		lamp.visible = not _power
		var owner_agent: AgentCube = lamp.get_parent()
		var sees: bool = owner_agent.skills.gear == GearData.NIGHT
		lamp.omni_range = NIGHT_LAMP if sees else LAMP
		lamp.light_color = Color(0.6, 1.0, 0.65) if sees else Color(1.0, 0.95, 0.85)


func _add_lamp(agent: AgentCube) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position.y = 2.4
	lamp.light_energy = 1.6
	lamp.visible = false
	agent.add_child(lamp)
	_lamps.append(lamp)


func _make_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


func _fade_in() -> void:
	_fade.color.a = 1.0
	_fade.create_tween().tween_property(_fade, "color:a", 0.0, 0.7)


func _on_control_changed(agent: AgentCube) -> void:
	get_tree().call_group(Coin.GROUP, "retarget", agent)
	_shop.set_agent(agent)
