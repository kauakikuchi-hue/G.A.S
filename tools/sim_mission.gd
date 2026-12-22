extends SceneTree
## Joga uma missão inteira sem janela e imprime o resultado, para medir a dificuldade.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tools/sim_mission.gd -- brain F 1
## brain = a IA joga pelo jogador; idle = o jogador fica parado. Depois, a letra e a semente.
## Um quarto número dá a cada agente essa quantidade de pontos, gastos ao acaso.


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
	if a[0] == "brain":
		for m: AgentCube in sq.members:
			(m.get_node("Brain") as AgentBrain).plays_for_player = true
	var falls: int = 0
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
		if last > 0 and not shop.is_open() and not d.leaving and frames - wave_at > 5400:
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
	print("SIM ", a, " ganhou=", d.won, " baixas=", sq.casualties(), " $", p.wallet.money, out)
	quit()


func _teach(squad: Squad, points: int) -> void:
	var tree: SkillTree = SkillTree.load_tree()
	for agent: AgentCube in squad.members:
		agent.skills.learned.points = points
		while agent.skills.learned.points > 0:
			agent.skills.learned.learn(tree.of_number(agent.number()).pick_random())
		agent.skills.apply_body()
