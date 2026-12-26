extends SceneTree
## Um robô joga o bunker inteiro sem janela e imprime tempo, quedas e onde travou.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tools/sim_bunker.gd -- 1 F
## (semente, letra). Com uma pasta no fim e janela aberta, grava telas nela;
## um número depois dela começa nesse andar, e "chefe" depois vai direto ao chefe.
## Opções de ambiente: GAS_FLOOR joga só esse andar, GAS_NUM troca o número do jogador e
## GAS_IDLE=1 o deixa parado durante as lutas. GAS_SOLO=1 enfrenta o vilão sem chamar herói.

const MAX_FRAMES: int = 60 * 60 * 50
const STUCK: int = 60 * 45
## Pontos que a equipe costuma ter ganho até cada grau.
const POINTS: Dictionary[String, int] = {"F": 1, "E": 2, "D": 4, "C": 5, "B": 7, "A": 9}
## Um andar mais longo que isto é uma volta sem fim.
const LONG_FLOOR: int = 60 * 900

var _room: Node
var _d: BunkerDirector
var _squad: Squad
var _log: String = ""
var _shots: String = ""
var _hurt: Dictionary[String, int] = {}
var _idle: bool = false
var _fight_frames: int = 0
var _still: int = 0
var _dmg_player: float = 0.0
var _dmg_allies: float = 0.0
var _dmg_other: float = 0.0
var _hits_player: int = 0
var _hits_allies: int = 0
var _kills_player: int = 0
var _kills_allies: int = 0
var _known: Dictionary = {}
var _attackers: int = 0
var _awake: int = 0
var _rises: int = 0
var _finishes: int = 0
var _executed: int = 0
var _most: int = 0


func _initialize() -> void:
	_go()


func _go() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	seed(int(a[0]))
	_shots = a[2] if a.size() > 2 else ""
	_room = (load("res://levels/bunker/bunker.tscn") as PackedScene).instantiate()
	var player: AgentCube = _room.get_node("Player")
	_idle = OS.get_environment("GAS_IDLE") == "1"
	player.tag = (OS.get_environment("GAS_NUM") if OS.get_environment("GAS_NUM") else "1") + a[1]
	player.is_player = false
	_d = _room.get_node("Director")
	_d.rng.seed = int(a[0])
	root.add_child(_room)
	await physics_frame
	_squad = _d.squad
	var only: int = int(OS.get_environment("GAS_FLOOR"))
	if only > 1:
		_d.start_floor(only - 1)
	if a.size() > 3:
		_d.start_floor(int(a[3]) - 1)
	if a.size() > 4:
		_skip_to_exit()
	for agent: AgentCube in _squad.members:
		agent.damageable.damaged.connect(_on_hurt)
		agent.finish.landed.connect(func(_e: EnemyCube) -> void: _finishes += 1)
		agent.finished_off.connect(func() -> void: _executed += 1)
		_teach(agent, POINTS[a[1]])
	var frames: int = 0
	var floor_at: int = 0
	var last_floor: int = 0
	var quiet: int = 0
	var alive: int = 0
	var spot: Vector3 = Vector3.ZERO
	var result: String = "TEMPO"
	var hero: String = ""
	while frames < MAX_FRAMES:
		await physics_frame
		_answer_paper()
		frames += 1
		for agent: AgentCube in _squad.members:
			var mind: AgentBrain = agent.get_node("Brain")
			mind.plays_for_player = not (_idle and agent == _squad.player and _resting())
			if not mind.plays_for_player and agent == _squad.player:
				agent.move_intent = Vector3.ZERO
				if agent.shot.is_aiming():
					agent.shot.cancel()
			mind.errand = (
				_steady_errand(mind.errand, frames)
				if agent == _squad.player and frames % 10 == 0
				else mind.errand
			)
		_measure()
		if _shots and frames % 420 == 0:
			_photo(frames)
		if _d.floor_index != last_floor:
			_note(last_floor, frames - floor_at)
			floor_at = frames
			last_floor = _d.floor_index
		_call_hero()
		if is_instance_valid(_d.radio.hero) and hero.is_empty():
			hero = " heroi=%s aos %ds" % [_d.radio.data.display_name, (frames - floor_at) / 60]
		if _d.stage == BunkerDirector.Stage.LEAVING:
			result = "VENCEU" if _d.won else "PERDEU"
			break
		if only > 0 and _d.stage == BunkerDirector.Stage.SHOP:
			result = "PASSOU"
			break
		quiet += 1
		if _squad.player.global_position.distance_to(spot) > 3.0 or _d.is_resting():
			spot = _squad.player.global_position
			quiet = 0
		if _d.alive_count() != alive:
			alive = _d.alive_count()
			quiet = 0
		if quiet > (STUCK * 5 if _idle else STUCK) or frames - floor_at > LONG_FLOOR:
			result = (
				"PRESO em %s sala %s indo a %s"
				% [spot.snapped(Vector3.ONE * 0.1), FloorMap.cell_of(spot), _errand()]
			)
			result += _why()
			_describe()
			break
	_note(last_floor, frames - floor_at)
	_report()
	print(
		"SIM ", a, " ", result, " ", frames / 3600, "min $", _squad.player.wallet.money, _log, hero
	)
	quit()


## Quem fez o quê nas lutas, para comparar o jogador com os aliados.
func _report() -> void:
	var fought: float = maxf(_fight_frames, 1.0)
	print("LUTA ", _fight_frames / 60, "s, golpes ao mesmo tempo: ", _most)
	print(
		"DANO jogador ",
		int(_dmg_player),
		" aliados ",
		int(_dmg_allies),
		" outros ",
		int(_dmg_other)
	)
	print("ACERTOS jogador ", _hits_player, " aliados ", _hits_allies)
	print("DERRUBOU jogador ", _kills_player, " aliados ", _kills_allies)
	print("FINALIZOU ", _finishes, " LEVANTARAM ", _rises, " EXECUTADOS ", _executed)
	print("MEDIA atacando ", _attackers / fought, " acordados ", _awake / fought)


## Um caminho até o fim, depois o outro.
func _teach(agent: AgentCube, points: int) -> void:
	var known: SkillSet = agent.skills.learned
	known.points = points
	known.training = points - 1
	for path: SkillPath in SkillTree.load_tree().paths:
		if path.number != agent.number() and path.number != 0:
			continue
		while known.learn(path):
			pass
	agent.skills.apply_body()
	agent.damageable.health = agent.damageable.max_health


## O robô escolhe a primeira ficha de qualquer papel que abrir.
func _answer_paper() -> void:
	var screen: PaperScreen = _d.find_child("PaperScreen", true, false) as PaperScreen
	if screen:
		screen.press(0)


## Pula direto para a sala do chefe.
func _skip_to_exit() -> void:
	var map: FloorMap = _d.map
	map.open_room(_d.plan.exit)
	var at: Vector3 = FloorMap.center_of(_d.plan.exit) + Vector3(0.0, 0.0, 5.8)
	for agent: AgentCube in _squad.members:
		agent.global_position = at + Vector3(randf() - 0.5, 0.0, randf() - 0.5)


func _why() -> String:
	var mind: AgentBrain = _squad.player.get_node("Brain")
	var text: String = " alvo=nada"
	if is_instance_valid(mind._target):
		var body: EnemyCube = mind._target.body() as EnemyCube
		text = (
			" alvo=%s em %s dorme=%s bloqueia=%s"
			% [
				body.name,
				body.global_position,
				body.asleep,
				mind._target.blocks(
					(body.global_position - _squad.player.global_position).normalized()
				)
			]
		)
	if is_instance_valid(_d.boss):
		text += (
			" chefe=%s dorme=%s vivo=%s"
			% [_d.boss.global_position, _d.boss.asleep, _d.boss.is_alive()]
		)
	return (
		text
		+ (
			" saida=%s intencao=%s vel=%s n=%s balas=%s"
			% [
				_d.plan.exit,
				_squad.player.move_intent,
				_squad.player.velocity,
				_squad.player.number(),
				_squad.player.shot.magazine.rounds,
			]
		)
	)


## O que há em volta, para entender uma trava.
func _describe() -> void:
	var here: Vector2i = FloorMap.cell_of(_squad.player.global_position)
	print("PERIGO ", _squad.hazard, " raio ", _squad.hazard_radius, " tarefas ", _squad.duties)
	print("LACRADA ", _d._shut, " vivos ", _d.alive_count(), " estagio ", _d.stage)
	for agent: AgentCube in _squad.members:
		var at: Vector3 = agent.global_position.snapped(Vector3.ONE * 0.1)
		print("  agente ", agent.number(), " ", at, " vida ", agent.damageable.health)
	for enemy: EnemyCube in _d._home:
		var file: String = enemy.stats.resource_path.get_file()
		var state: String = (
			" dorme=%s vel=%s quadro=%d" % [enemy.asleep, enemy.velocity, enemy._frame]
		)
		print("  inimigo ", file, " ", enemy.global_position, " casa ", _d._home[enemy], state)
	for door: FloorDoor in _d.map.doors:
		if door.link.joins(here):
			var kind: String = FloorLink.Kind.find_key(door.link.kind)
			print(
				(
					"  porta %s-%s %s aberta=%s lacrada=%s"
					% [door.link.from, door.link.to, kind, door.is_open(), door.sealed]
				)
			)
	for node: Node in _d.map.find_children("*", "Node3D", true, false):
		var station: Station = node as Station
		if station and station.is_open():
			var who: String = "%d em %s" % [station.number, station.spot.global_position]
			print("  trabalho ", station.kind.title, " ", who, " ", station.progress())


func _note(index: int, frames: int) -> void:
	var falls: int = 0
	var up: Array = []
	for agent: AgentCube in _squad.members:
		falls += _squad.clock_of(agent).falls
		up.append(int(agent.damageable.health))
	var names: Array = _d.mishaps.map(
		func(m: Mishap) -> String: return (m.get_script() as GDScript).get_global_name()
	)
	_log += " | andar%d %ds quedas%d vida%s %s" % [index + 1, frames / 60, falls, up, names]
	_log += " " + str(_hurt)
	_hurt = {}


## Soma o dano sofrido por tipo de golpe, para saber o que está matando.
func _on_hurt(attack: AttackData, _dir: Vector3, _point: Vector3) -> void:
	var key: String = attack.resource_path.get_file().get_basename().trim_prefix("attack_")
	_hurt[key] = _hurt.get(key, 0) + int(attack.damage)


func _photo(frames: int) -> void:
	root.get_texture().get_image().save_png("%s/bunker_%05d.png" % [_shots, frames])


## O que falta fazer, na ordem de um jogador cuidadoso: caixas, trabalhos, salas e a saída.
func _errand() -> Vector3:
	var map: FloorMap = _d.map
	var here: Vector3 = _squad.player.global_position
	if _d.stage == BunkerDirector.Stage.SHOP:
		var shop: Shop = _room.get_node("Shop") as Shop
		for i: int in shop.offers().size():
			shop.buy(i)
		return _use(shop.way_out())
	if map.plan.rooms.has(_d._shut):
		return _nearest_foe(here)
	var best: Vector3 = Vector3.INF
	var best_cost: float = INF
	for node: Node in map.find_children("*", "Node3D", true, false):
		var goal: Vector3 = Vector3.INF
		var crate: LootCrate = node as LootCrate
		var station: Station = node as Station
		if crate and not crate.is_open():
			goal = crate.global_position
		elif station and station.is_open():
			goal = _use(station.spot)
		elif node is CodePanel and (node as CodePanel).enabled:
			goal = _use(_wrong_dial(node as CodePanel))
		elif node is KeyCard:
			goal = node.global_position
		if not goal.is_finite() or not map.is_open(FloorMap.cell_of(goal)) or _in_gas(goal):
			continue
		var cost: float = _cost(here, goal)
		if cost < best_cost:
			best = goal
			best_cost = cost
	if best.is_finite():
		return best
	for door: FloorDoor in map.doors:
		if door.is_open() or door.link.kind != FloorLink.Kind.OPEN:
			continue
		var side: Vector2i = door.link.from if map.is_open(door.link.from) else door.link.to
		if not map.is_open(side):
			continue
		var goal: Vector3 = door.global_position
		var cost: float = _cost(here, goal)
		if door.link.joins(map.plan.exit):
			cost += 5000.0
		if cost < best_cost:
			best = goal
			best_cost = cost
	return best if best.is_finite() else FloorMap.center_of(map.plan.exit)


## O que está dentro da nuvem fica para depois de fechar o registro.
func _in_gas(goal: Vector3) -> bool:
	return goal.distance_to(_squad.hazard) < _squad.hazard_radius + AgentBrain.HAZARD_EDGE


## Fica no mesmo destino até chegar ou ele deixar de valer.
func _steady_errand(old: Vector3, frames: int) -> Vector3:
	var next: Vector3 = _errand()
	if not old.is_finite() or old.distance_to(next) < 0.1:
		return next
	var here: Vector3 = _squad.player.global_position
	if frames % 300 == 0 or here.distance_to(old) < 2.6:
		return next
	return old


## Sala lacrada só abre com todos no chão: vai atrás de quem sobrou.
func _nearest_foe(here: Vector3) -> Vector3:
	var best: Vector3 = here
	var best_dist: float = INF
	for enemy: EnemyCube in _d._home:
		var dist: float = here.distance_to(enemy.global_position)
		if _d._home[enemy] == _d._shut and dist < best_dist:
			best = enemy.global_position
			best_dist = dist
	return best


## Chama quando o vilão acorda.
func _call_hero() -> void:
	if OS.get_environment("GAS_SOLO") == "1" or _d.fight == null:
		return
	if _d.radio.state == HeroRadio.State.FREE and _d.has_big_threat():
		var heroes: Array[HeroData] = HeroBook.load_heroes()
		_d.radio.call_hero(heroes[_d.rng.seed % 2])


func _wrong_dial(panel: CodePanel) -> InteractSpot:
	for i: int in panel.dials.size():
		if panel.shown[i] != panel.code[i]:
			return panel.dials[i]
	return null


func _cost(from: Vector3, to: Vector3) -> float:
	if from.distance_to(to) < 1.5:
		return 0.0
	var way: PackedVector3Array = PathGrid.current.way(from, to)
	return way.size() if not way.is_empty() else 9000.0


## Vai até o objeto e, chegando, aperta o botão dele se servir para o jogador.
func _use(spot: InteractSpot) -> Vector3:
	if spot == null:
		return Vector3.INF
	var away: Vector3 = spot.global_position - _squad.player.global_position
	if Vector2(away.x, away.z).length() <= Interactor.SETTINGS.reach and spot.serves(_squad.player):
		spot.used.emit(_squad.player)
	return spot.global_position


## Parado durante a luta; depois de 45 s sem fim, anda 5 s para não travar.
func _resting() -> bool:
	if not _d._is_fighting():
		_still = 0
		return false
	return _still % 3000 < 2700


func _measure() -> void:
	if _d._is_fighting():
		_fight_frames += 1
		_still += 1
	var now: int = 0
	for enemy: EnemyCube in _d._home:
		if not is_instance_valid(enemy):
			continue
		now += int(enemy.is_attacking() and not enemy is EnemyBoss)
		_most = maxi(_most, now)
		if not _known.has(enemy):
			_known[enemy] = enemy.life.health
			enemy.life.damaged.connect(_on_enemy_hurt.bind(enemy))
			enemy.life.rose.connect(func() -> void: _rises += 1)
		if _d._is_fighting() and not enemy.asleep:
			_awake += 1
			_attackers += int(enemy.is_attacking())
	for enemy: Variant in _known.keys():
		if is_instance_valid(enemy):
			_known[enemy] = (enemy as EnemyCube).life.health


func _on_enemy_hurt(_attack: AttackData, _dir: Vector3, _point: Vector3, enemy: EnemyCube) -> void:
	var lost: float = float(_known[enemy]) - enemy.life.health
	_known[enemy] = enemy.life.health
	var who: AgentCube = enemy.life.last_attacker as AgentCube
	var down: int = int(enemy.life.health <= 0.0)
	if who == null:
		_dmg_other += lost
	elif who == _squad.player:
		_dmg_player += lost
		_hits_player += 1
		_kills_player += down
	else:
		_dmg_allies += lost
		_hits_allies += 1
		_kills_allies += down
