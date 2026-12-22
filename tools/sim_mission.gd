extends SceneTree
## Joga uma missão inteira sem janela e imprime o resultado, para medir a dificuldade.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tools/sim_mission.gd -- brain F 1
## brain = a IA joga pelo jogador; idle = o jogador fica parado. Depois, a letra e a semente.
## Um quarto número dá a cada agente essa quantidade de pontos, gastos ao acaso.
## Com "gas" no fim, o agente do jogador usa o gás no começo de cada onda; com "gasall", a equipe.
## Com "boss", o Devorador já entra como mini-chefe.


func _initialize() -> void:
	_go()


func _go() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	seed(int(a[2]))
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	var p: AgentCube = room.get_node("Player")
	p.tag = "1" + a[1]
	p.is_player = false
	root.add_child(room)
	await physics_frame
	var sq: Squad = room.get_node("Squad")
	var d: WaveDirector = room.get_node("WaveDirector")
	if a.size() > 3:
		_teach(sq, int(a[3]))
	var shop: Shop = room.get_node("Shop")
	d.training = a.size() > 4 and a[4] == "boss"
	if a[0] == "brain":
		for m: AgentCube in sq.members:
			(m.get_node("Brain") as AgentBrain).plays_for_player = true
	var falls: int = 0
	var mutants: Dictionary = {}
	var clouds: Dictionary = {}
	var meals: int = 0
	var boss_frames: int = 0
	var frames: int = 0
	var out: String = ""
	var wave_at: int = 0
	var last: int = 0
	while frames < 60 * 600:
		await physics_frame
		frames += 1
		if d.wave != last and d.wave > 0:
			last = d.wave
			wave_at = frames
			if a.size() > 4 and a[4] == "gas":
				p.gas.request()
			elif a.size() > 4 and a[4] == "gasall":
				for m: AgentCube in sq.members:
					m.gas.request()
		for enemy: EnemyCube in d._alive:
			var eater: EnemyDevourer = enemy as EnemyDevourer
			if eater:
				meals = eater.meals()
				boss_frames += int(eater.is_boss())
		for node: Node in sq.get_children() + room.get_children():
			if node is MutantCloud:
				clouds[node.get_instance_id()] = true
		for node: Node in get_nodes_in_group(EnemyMutation.GROUP):
			if (node as EnemyMutation).is_mutated():
				mutants[node.get_instance_id()] = true
		if last > 0 and not shop.is_open() and not d.leaving and frames - wave_at > 9000:
			out += " | PRESO o%d" % last
			for e: EnemyCube in d._alive:
				out += (
					" ini%s v%s"
					% [
						str(e.global_position.snapped(Vector3.ONE * 0.1)),
						str(e.velocity.snapped(Vector3.ONE * 0.1))
					]
				)
			for m: AgentCube in sq.members:
				out += " %s%s" % [m.tag, str(m.global_position.snapped(Vector3.ONE * 0.1))]
			break
		if shop.is_open() or (d.leaving):
			falls = 0
			for m: AgentCube in sq.members:
				falls += sq.clock_of(m).falls
			var hp: Array = sq.members.map(
				func(m: AgentCube) -> int: return int(m.damageable.health)
			)
			out += " | o%d %ds hp%s q%d" % [last, (frames - wave_at) / 60, str(hp), falls]
			if d.leaving:
				break
			shop.close()
	print(
		"SIM ",
		a,
		" ganhou=",
		d.won,
		" baixas=",
		sq.casualties(),
		" refeicoes=",
		meals,
		" chefe_s=",
		boss_frames / 60,
		" nuvens=",
		clouds.size(),
		" mutantes=",
		mutants.size(),
		" $",
		p.wallet.money,
		out
	)
	quit()


func _teach(squad: Squad, points: int) -> void:
	var tree: SkillTree = SkillTree.load_tree()
	for agent: AgentCube in squad.members:
		agent.skills.learned.points = points
		while agent.skills.learned.points > 0:
			agent.skills.learned.learn(tree.of_number(agent.number()).pick_random())
		agent.skills.apply_body()
