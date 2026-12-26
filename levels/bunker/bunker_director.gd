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
## Um mutante acordado a esta distância segura o balcão da loja.
const FIGHT_DISTANCE: float = 14.0
const WINCH: WorkKind = preload("res://data/work/guincho.tres")
const GATE_VISITORS: int = 4
## Do meio da saída até a mesa da senha ou o guincho, e até o posto do elevador.
const GATE_AWAY: float = 3.6
const POST_AWAY: float = 3.4
## Lanterna de cada agente no escuro, em metros; com visão noturna, a maior.
const LAMP: float = 7.5
const NIGHT_LAMP: float = 16.0
## Vida que a parada no elevador devolve.
const REST_HEAL: float = 60.0
const SPOTLIGHT_FRAMES: int = 260
## Da queda do último agente até a kill cam.
const FALL_FRAMES: int = 60
const LEAVE_FRAMES: int = 100
## O mesmo tempo depois do Meteoro, que não tem kill cam: dá para ver o que sobrou do mapa.
const RUIN_FRAMES: int = 205
## Do meio da sala até onde a porta fechando já não encosta em ninguém.
const DOORSTEP: float = 7.0
## A casa de quem veio atraído pelo rádio: não é de sala nenhuma e não paga moeda.
const HORDE: Vector2i = Vector2i(-99, -99)
## Do meio da sala até onde a horda aparece: na sala ao lado ou, com a porta fechada, já dentro.
const NEXT_DOOR: float = 10.5
const INSIDE_DOOR: float = 6.0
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
var contract: ContractRun = ContractRun.new()
## A chamada do herói, que vale para a missão inteira.
var radio: HeroRadio = HeroRadio.new().setup(self)
var prizes: RoomPrizes = RoomPrizes.new().setup(self)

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
## Corpo do mutante que deu o último golpe na equipe; nulo se foi outra coisa.
var _killer: EnemyStats
## Placa de quem levou o último golpe.
var _fallen: String = "1F"
## A mesa da senha ou o guincho: liga quando o capanga cai.
var _gate: WorkObject
var _post: ExitPost
## Quadros que faltam da cena de morte.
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
	add_child(contract.setup(self))
	_add_menu()
	Session.restore(_player)
	_grade = GradeTable.load_table().of_tag(_player.tag)
	_offset = _grade.wave_offset
	floors = MissionData.for_letter(_grade.letter).floors
	squad.assemble(_player)
	squad.strikes.limit = _grade.strikers
	squad.wiped.connect(_fail)
	squad.control_changed.connect(_on_control_changed)
	for agent: AgentCube in squad.members:
		_add_lamp(agent)
		agent.damageable.damaged.connect(_remember_blow.bind(agent))
		agent.damageable.toughness = _grade.damage_taken
	add_child(radio)
	radio.listen()
	radio.called.connect(func(_who: HeroData) -> void: announced.emit("ELES OUVIRAM O RÁDIO"))
	radio.arrived.connect(_on_hero_arrived)
	start_floor(clampi(Session.first_floor, 0, floors.size() - 1))
	Session.first_floor = 0


## Troca de andar: monta o novo e leva a equipe para a entrada dele.
func start_floor(index: int) -> void:
	if map:
		contract.leave_floor()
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
	_begin_dark()
	_follow_team()
	_score.set_floor(data.ambience)
	announced.emit.call_deferred(data.display_name)
	floor_started.emit(map)


## No contrato sem luz o andar 1 já começa no gerador desligado.
func _begin_dark() -> void:
	for mishap: Mishap in mishaps:
		if contract.is_dark(floor_index) and mishap is MishapBlackout:
			mishap.begin()


func _add_menu() -> void:
	var menu: GameMenu = GameMenu.new()
	menu.in_mission = true
	menu.squad = squad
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
	if data_now().wet or map.water_level > 0.0:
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


## Algum mutante acordado perto do jogador, de pé ou caído.
func _is_fighting() -> bool:
	for enemy: EnemyCube in _home:
		var away: float = enemy.global_position.distance_to(squad.player.global_position)
		if not enemy.asleep and away < FIGHT_DISTANCE:
			return true
	return false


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


## Gente demais para uma sala: entra por todas as portas abertas ou, na sala trancada, já do lado de
## dentro delas. Quem vem assim não paga nada.
func send_horde(count: int, letters: String) -> Array[EnemyCube]:
	var here: Vector2i = FloorMap.cell_of(squad.player.global_position)
	var middle: Vector3 = FloorMap.center_of(here)
	var gates: Array[Vector3] = []
	for next: Vector2i in plan.neighbors(here) if plan.rooms.has(here) else []:
		var way: Vector3 = (FloorMap.center_of(next) - middle).normalized()
		if _is_sealed(here):
			gates.append(middle + way * INSIDE_DOOR)
		elif map.is_open(next):
			gates.append(middle + way * NEXT_DOOR)
	if gates.is_empty():
		gates = _far_corners(here)
	var horde: Array[EnemyCube] = []
	for i: int in count:
		var gate: Vector3 = gates[i % gates.size()]
		var beside: Vector3 = gate + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 1.2
		var letter: String = letters[rng.randi_range(0, letters.length() - 1)]
		var spot: Vector3 = map.grid.free_spot(gate, beside)
		horde.append(_spawn(letter, HORDE, spot, false))
	return horde


## O rádio acorda quem dorme na sala da equipe.
func wake_near() -> void:
	_wake_room(FloorMap.cell_of(squad.player.global_position))


## O vilão ou um capanga acordado e de pé: o que vale o tempo de um herói.
func has_big_threat() -> bool:
	return _boss_awake()


## Onde o herói pousa: entre a equipe e o que a ameaça.
func hero_spot() -> Vector3:
	var here: Vector3 = _on_ground(squad.player.global_position)
	if not _boss_awake():
		return map.grid.free_spot(here, here + Shop.SCREEN_DOWN * 3.0)
	var foe: Vector3 = _on_ground(boss.global_position)
	var room: float = boss.stats.body_size.x * 0.5 + RadioData.load_data().landing_room
	var middle: Vector3 = here.lerp(foe, 0.5)
	if middle.distance_to(foe) >= room:
		return map.grid.free_spot(here, middle)
	return _before_boss(here, foe, room)


## Com o vilão colado na equipe, o herói sumiria dentro dele: pousa à frente dele na tela, do
## lado em que o jogador não está. Se a parede não deixa, do lado com mais espaço.
func _before_boss(here: Vector3, foe: Vector3, room: float) -> Vector3:
	var side: float = -1.0 if (here - foe).dot(Shop.SCREEN_RIGHT) > 0.0 else 1.0
	var best: Vector3 = foe
	for turn: float in [side, -side, 0.0]:
		var way: Vector3 = (Shop.SCREEN_DOWN + Shop.SCREEN_RIGHT * turn).normalized()
		var spot: Vector3 = map.grid.free_spot(foe, foe + way * room)
		if spot.distance_to(foe) > best.distance_to(foe) + 0.01:
			best = spot
	return best


func _on_ground(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


func _is_sealed(cell: Vector2i) -> bool:
	return cell == _shut or (cell == plan.exit and _boss_awake())


func _draw_plan(data: FloorData) -> void:
	var kinds: Array[GDScript] = [
		MishapBlackout, MishapAlarm, MishapFlood, MishapLocked, MishapGasLeak, MishapCollapse
	]
	var picked: Array[GDScript] = []
	while picked.size() < data.mishaps:
		picked.append(kinds.pop_at(rng.randi_range(0, kinds.size() - 1)))
	if contract.is_dark(floor_index) and not picked.has(MishapBlackout):
		picked.append(MishapBlackout)
	var features: Array[StringName] = contract.features(floor_index)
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
	var modules: Dictionary[StringName, GDScript] = {
		&"wounded": ModuleWounded,
		&"watch": ModuleWatch,
		&"dark": ModuleDark,
		&"lasers": ModuleLasers,
		&"vault": ModuleVault,
		&"toxic": ModuleToxic,
	}
	for i: int in 3:
		code[i] = rng.randi_range(2, CodePanel.MAX_DIGIT)
		var room: FloorRoom = plan.room_with(Clue.FEATURES[i])
		if room == null:
			continue
		var clue: Clue = Clue.make(i as Clue.Kind, code[i])
		if i == Clue.Kind.MARKS:
			map.look.hang(clue, room, map.room_node(room.cell))
			continue
		map.room_node(room.cell).add_child(clue)
		clue.global_position = map.spots(room.cell, "s")[0]
	for room: FloorRoom in plan.rooms.values():
		for spot: Vector3 in map.spots(room.cell, "L"):
			_add_crate(room.cell, spot)
		if modules.has(room.feature):
			var module: TeamModule = modules[room.feature].new() as TeamModule
			module.setup(self, room.cell)
			module.position = map.spots(room.cell, "s")[0]
			map.room_node(room.cell).add_child(module)
			for spot: Vector3 in module.crate_spots():
				_add_crate(room.cell, spot)
	for mishap: Mishap in mishaps:
		mishap.furnish()
		if mishap is MishapLocked:
			mishap.begin()
	contract.furnish()
	_furnish_exit()


## O que tranca a saída e o posto que chama o elevador, longe de onde o barman monta o balcão.
func _furnish_exit() -> void:
	var middle: Vector3 = FloorMap.center_of(plan.exit)
	var bar: Array[Vector2i] = Shop.ground(middle)
	_gate = null
	_post = null
	match data_now().gate:
		"senha":
			var panel: CodePanel = CodePanel.new().setup(code)
			panel.solved.connect(_open_shop)
			_gate = panel
		"porta":
			var winch: Station = Station.new().setup(squad, WINCH)
			winch.enabled = false
			winch.done.connect(_open_shop)
			_gate = winch
		_:
			return
	_gate.put(map, middle + Shop.SCREEN_RIGHT * GATE_AWAY, bar)
	_post = ExitPost.new().setup()
	_post.put(map, middle + Shop.SCREEN_DOWN * POST_AWAY, bar)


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
			if not mishap.is_running() and not mishap is MishapLocked and not _is_solved(mishap):
				mishap.begin()
	_cell = Vector2i(-9, -9)


## O apagão do contrato pode já ter sido consertado quando o vilão resolve agir.
func _is_solved(mishap: Mishap) -> bool:
	return is_instance_valid(mishap.station) and mishap.station.is_finished()


## Quanto mais fundo a sala e maior o grau, mais difícil o grupo.
func _fill_room(room: FloorRoom) -> void:
	var data: FloorData = data_now()
	var deepest: float = maxf(plan.rooms[plan.exit].depth, 1.0)
	var last: int = data.groups.size() - 1
	var level: int = roundi(minf(room.depth / deepest, 1.0) * (last - 2)) + _offset / 2
	level += rng.randi_range(-1, 1) + ContractBoard.risk().steps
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
	var life: Damageable = enemy.get_node("Damageable")
	life.revive(life.max_health * _grade.enemy_power)
	life.died.connect(_on_enemy_died.bind(enemy))
	return enemy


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
		add_child(fight)


## O capanga viu a equipe: a sala fecha com todos dentro.
func _begin_boss() -> void:
	_shut_in(plan.exit)


## Fecha as portas da sala com a equipe inteira dentro.
func _shut_in(cell: Vector2i) -> void:
	map.seal_room(cell, true)
	var gate: Vector3 = _inside(cell)
	var middle: Vector3 = FloorMap.center_of(cell)
	contract.gather(gate)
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
	if not is_instance_valid(boss) or boss.asleep:
		return false
	return boss.is_alive() or boss.life.is_fallen()


func _on_enemy_died(enemy: EnemyCube) -> void:
	var cell: Vector2i = _home.get(enemy, _cell)
	_home.erase(enemy)
	if stage == Stage.LEAVING:
		return
	if cell == HORDE:
		return
	Coin.drop(self, enemy.global_position, enemy.stats.money, squad.player)
	if enemy == boss:
		_on_boss_down()
	elif not _home.values().has(cell):
		if cell == _shut:
			map.seal_room(cell, false)
			_shut = Vector2i(-9, -9)
		_clear_room()
		prizes.deliver(cell, enemy.global_position)


## Vida de volta para a equipe e para a testemunha; sem convênio, a metade.
func _rest(health: float) -> void:
	squad.rest(health * ContractBoard.risk().heal)
	contract.heal(health * ContractBoard.risk().heal)


func _clear_room() -> void:
	_rest(data_now().heal_on_clear)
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
	if _gate == null:
		_win()
		return
	ReactionOffer.start(self)
	_gate.set(&"enabled", true)
	if _gate is Station:
		call_reinforcements(GATE_VISITORS)


func _on_key_taken() -> void:
	for mishap: Mishap in mishaps:
		if mishap is MishapLocked:
			mishap.finish()


## O elevador abriu: compras antes de descer.
func _open_shop() -> void:
	stage = Stage.SHOP
	_rest(REST_HEAL)
	_shop.global_position = FloorMap.center_of(plan.exit)
	_shop.open(squad.player, ExitPost.KIND.title, squad.standing(), _post)


func _on_hero_arrived(data: HeroData) -> void:
	announced.emit(data.display_name.to_upper() + "!")


## O herói fica com o holofote; quem fez o trabalho sai pelos fundos.
func _win() -> void:
	won = true
	_leave_left = LEAVE_FRAMES
	if radio.hero == null:
		HeroCredit.applaud(self)
		_spotlight(false)
	elif HeroCredit.is_from_team(fight.villain):
		_dispute_credit()
	else:
		_spotlight(true)
	stage = Stage.LEAVING


## O último golpe foi da equipe: antes da tela final, um papel decide quem leva a glória.
func _dispute_credit() -> void:
	var credit: HeroCredit = HeroCredit.new().setup(self)
	add_child(credit)
	radio.hero.sulk()
	if squad.player.camera:
		squad.player.camera.follow(radio.hero)
	_leave_left = SPOTLIGHT_FRAMES + credit.wait()
	credit.settled.connect(
		func(signed: bool) -> void:
			_spotlight(signed)
			if not signed:
				credit.show_team(squad.player.camera)
	)


func _spotlight(on_hero: bool) -> void:
	_leave_left = SPOTLIGHT_FRAMES
	if not on_hero:
		announced.emit("A EQUIPE SALVOU O DIA")
		return
	radio.hero.celebrate()
	if squad.player.camera:
		squad.player.camera.follow(radio.hero)
	announced.emit("%s SALVOU O DIA" % radio.hero.data.display_name.to_upper())


func _fail() -> void:
	if stage == Stage.LEAVING:
		return
	won = false
	_shop.close()
	var wait: int = RUIN_FRAMES if _last_blow == AttackData.Death.METEOR else FALL_FRAMES
	_leave_left = LEAVE_FRAMES + wait
	stage = Stage.LEAVING


## A última morte vista de perto, se ela tiver uma cena.
func _show_death() -> void:
	var seen: bool = GameSettings.value("kill_cam")
	# No online a espera é igual para todos, mesmo para quem desligou a cena.
	if not KillCam.has_scene(_last_blow) or not (seen or Online.on()):
		return
	_show_left = KillCam.FRAMES
	if not seen:
		return
	var show: KillCam = KillCam.play(self, _last_blow, _killer, _fallen)
	if not Online.on():
		# Sozinho dá para pular.
		show.finished.connect(func() -> void: _show_left = 0)


func _remember_blow(attack: AttackData, _dir: Vector3, _point: Vector3, victim: AgentCube) -> void:
	_last_blow = attack.death
	_fallen = victim.tag
	var enemy: EnemyCube = victim.damageable.last_attacker as EnemyCube
	_killer = enemy.stats if enemy else null


func _physics_process(_delta: float) -> void:
	if Pilot.main().is_fed() and Pilot.main().just_pressed(&"give_up"):
		_fail()
	var team: Array[AgentCube] = squad.standing()
	map.look.follow(squad.party.people(), squad.party.viewed())
	if SimClock.now() % 4 == 0:
		map.watch_doors(team, contract.walker())
	_follow_team()
	match stage:
		Stage.SHOP:
			_shop.wait_for_calm(_is_fighting())
			if not _shop.is_open():
				start_floor(floor_index + 1)
				_fade_in()
		Stage.LEAVING:
			if _show_left > 0:
				_show_left -= 1
				return
			_leave_left -= 1
			if _leave_left == LEAVE_FRAMES and not won:
				_show_death()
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
	if fight or _boss_awake():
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
	map.look.set_power(_power)
	for lamp: OmniLight3D in _lamps:
		lamp.visible = not _power
		var owner_agent: AgentCube = lamp.get_parent()
		var sees: bool = owner_agent.skills.gear == GearData.NIGHT
		lamp.omni_range = NIGHT_LAMP if sees else LAMP
		lamp.light_color = Color(0.82, 0.74, 1.0) if sees else Color(0.97, 0.94, 1.0)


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
