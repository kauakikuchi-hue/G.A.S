extends SceneTree
## Uma ponta da prova do online, nesta máquina e sem janela. Rode duas ao mesmo tempo:
## godot --headless --path . -s res://tools/net_probe.gd -- host 24999 3600
## godot --headless --path . -s res://tools/net_probe.gd -- guest 24999 3600
## Uma letra no fim escolhe o grau, e com ele o mapa; "briga" depois dela põe mutantes acordados
## em volta da equipe, para provar quedas e finalizações.
## Cada ponta aperta botões sorteados e imprime a soma do estado de tempos em tempos.

## Um mutante de cada tipo comum, e mais perseguidores.
const BRAWL: Array[String] = ["p", "i", "a", "p", "s", "b", "p"]

var _log: PackedStringArray = PackedStringArray()
var _seen: Dictionary[AgentCube, bool] = {}
var _brawl_tick: int = -1
var _fell: int = 0
var _rose: int = 0
var _finished: int = 0
var _agents_down: int = 0
var _agents_lost: int = 0


func _initialize() -> void:
	_go()


func _go() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var hosting: bool = a[0] == "host"
	RunSave.path = "user://probe_%s.json" % a[0]
	await process_frame
	var online: Online = Online.hub(self)
	if hosting:
		# O host já jogou um pouco antes: a sala nova não pode depender disso.
		change_scene_to_file(Session.MISSION)
		for i: int in 90:
			await physics_frame
		change_scene_to_file(Session.LOBBY)
		await physics_frame
		await physics_frame
		online.host(false, a[1].to_int())
	else:
		await create_timer(1.0).timeout
		online.join_address("127.0.0.1", a[1].to_int())
	var waited: int = 0
	while not Online.on() and waited < 1500:
		await physics_frame
		waited += 1
	if not Online.on():
		print("PROVA ", a[0], " não ligou: ", online.notice)
		quit(1)
		return
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11 if hosting else 22
	var since: int = Time.get_ticks_msec()
	var epoch: int = online._epoch
	var sent: bool = false
	while Online.on() and online.tick < a[2].to_int():
		if online._epoch != epoch:
			# Entrou mais gente: todos recomeçaram.
			epoch = online._epoch
			sent = false
			_log.clear()
		if online.tick == 60 and not sent:
			sent = true
			var player: AgentCube = current_scene.get_node("Player") as AgentCube
			if a.size() > 3:
				player.tag = "1" + a[3]
			Session.store(player)
			Online.change_scene(Session.MISSION)
		if a.size() > 4 and online.tick > 120 and online.tick != _brawl_tick:
			_brawl_tick = online.tick
			_brawl(online.tick)
		if online.tick % 12 == 0:
			_press(dice)
		if online.tick % 300 == 0:
			_log.append("%d:%d" % [online.tick, online._fingerprint()])
		await physics_frame
	var seconds: float = (Time.get_ticks_msec() - since) / 1000.0
	print("PROVA ", a[0], " quadros ", online.tick, " em ", seconds, "s ", online.notice)
	print("SOMAS ", " ".join(_log))
	if a.size() > 4:
		print("BRIGA caíram ", _fell, " levantaram ", _rose, " finalizados ", _finished)
		print("BRIGA agentes no chão ", _agents_down, " perdidos ", _agents_lost)
	online.leave()
	quit()


func _press(dice: RandomNumberGenerator) -> void:
	for action: StringName in Pilot.ACTIONS:
		# Desistir acabaria com a missão no começo.
		if action in [&"new_recruit", &"give_up"]:
			continue
		var odds: float = 0.4 if String(action).begins_with("move") else 0.15
		if String(action).begins_with("member") or action == &"next_member":
			odds = 0.02
		if dice.randf() < odds:
			Input.action_press(action)
		else:
			Input.action_release(action)


## A mesma briga nas duas pontas, nos mesmos quadros: metade dos mutantes entra quase caída.
func _brawl(tick: int) -> void:
	var director: BunkerDirector = current_scene.get_node_or_null("Director") as BunkerDirector
	if director == null or director.squad == null:
		return
	for agent: AgentCube in director.squad.members:
		if not _seen.has(agent):
			_seen[agent] = true
			agent.finish.landed.connect(func(_enemy: EnemyCube) -> void: _finished += 1)
			agent.finished_off.connect(func() -> void: _agents_lost += 1)
			agent.damageable.died.connect(func() -> void: _agents_down += 1)
	if tick % 300 != 180:
		return
	var middle: Vector3 = director.squad.player.global_position
	for i: int in BRAWL.size():
		var side: Vector3 = Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, i * TAU / BRAWL.size())
		var spot: Vector3 = PathGrid.current.free_spot(middle, middle + side)
		var enemy: EnemyCube = director._spawn(BRAWL[i], FloorMap.cell_of(middle), spot, false)
		enemy.life.downed.connect(func() -> void: _fell += 1)
		enemy.life.rose.connect(func() -> void: _rose += 1)
		if i % 2 == 0:
			enemy.life.health = 8.0
