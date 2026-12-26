class_name HubScreens
extends RefCounted
## As telas da base que abrem de qualquer sala, e a parte de habilidades que o barman vende. Cada
## escolha guarda a run na hora, como sempre.


## O armário: vestir o equipamento que a equipe já tem. A outra aba é a tela de quem vai.
static func locker(map: Node, agent: AgentCube) -> ShopScreen:
	var choose: Callable = func() -> void:
		if map.is_inside_tree():
			SelectScreen.open(map, agent)
	var gears: Callable = func() -> Array[ShopRow]: return LockerShelf.gears(agent)
	var wear: Callable = func(index: int) -> bool:
		return keep(map, agent, LockerShelf.wear(agent, index))
	var parts: Array[ShopPart] = [
		ShopPart.leading("AGENTES", choose),
		ShopPart.make("EQUIPAMENTO", gears, wear).with_sound(&"ui_ok", -8.0),
	]
	return _open(map, agent, parts)


## O treino: vida, dano, velocidade e tolerância ao gás de quem entrou.
static func training(map: Node, agent: AgentCube) -> ShopScreen:
	return _open(map, agent, [_learning("TREINO", map, agent, 0).shaped(4, 3)] as Array[ShopPart])


## Os três caminhos do número de agora, para o barman vender ao lado dos itens.
static func skills(map: Node, agent: AgentCube) -> ShopPart:
	var number: int = agent.number()
	return _learning("HABILIDADES DO %d" % number, map, agent, number).shaped(3, 3)


## Guarda a run depois de uma escolha que deu certo. No disco, só se `map` é a cena aberta.
static func keep(map: Node, agent: AgentCube, done: bool = true) -> bool:
	if done:
		Session.store(agent)
		if map.get_tree().current_scene == map:
			Session.save()
	return done


static func _learning(title: String, map: Node, agent: AgentCube, number: int) -> ShopPart:
	var paths: Array[SkillPath] = SkillTree.load_tree().of_number(number)
	return ShopPart.make(
		title,
		func() -> Array[ShopRow]: return SkillShelf.rows(agent.skills.learned, paths),
		func(index: int) -> bool:
			return keep(map, agent, SkillShelf.learn(agent.skills.learned, paths, index)),
		func() -> String: return SkillShelf.purse(agent.skills.learned, paths)
	)


static func _open(map: Node, agent: AgentCube, parts: Array[ShopPart]) -> ShopScreen:
	var stage: AgentStage = AgentStage.new().setup(agent)
	map.add_child(stage)
	var screen: ShopScreen = ShopScreen.new().setup(parts, stage)
	screen.tree_exited.connect(stage.queue_free)
	map.add_child(screen)
	return screen
