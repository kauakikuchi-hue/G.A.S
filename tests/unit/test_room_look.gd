extends GutTest
## Quem vê o quê: a parede do fundo só fica inteira na sala do agente desta tela, e a pista riscada
## nela aparece limpa. Só a aparência muda, nunca o sorteio da missão.

const Shape: GDScript = preload("res://tests/unit/test_room_shape.gd")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const FLOOR_1: FloorData = preload("res://data/floor_1.tres")
const LEFT: Vector2i = Vector2i(1, 1)
const RIGHT: Vector2i = Vector2i(2, 1)

var _map: FloorMap


func after_each() -> void:
	PathGrid.current = null
	if is_instance_valid(_map):
		_map.free()


## Duas salas vizinhas com uma porta no meio.
func _two_rooms(data: FloorData, feature: StringName = &"") -> FloorPlan:
	var plan: FloorPlan = Shape.lone_plan(RoomLayouts.START[0], 0)
	plan.rooms[LEFT].feature = feature
	var next: FloorRoom = FloorRoom.new()
	next.cell = RIGHT
	next.layout = RoomLayouts.ROOMS[0]
	plan.rooms[RIGHT] = next
	plan.exit = RIGHT
	var link: FloorLink = FloorLink.new()
	link.from = LEFT
	link.to = RIGHT
	plan.links.append(link)
	_map = FloorMap.new()
	add_child(_map)
	_map.build(plan, data)
	return plan


func _look_of(cell: Vector2i) -> RoomLook:
	return _map.room_node(cell).find_children("*", "RoomLook", true, false)[0] as RoomLook


func test_parede_inteira_so_na_sala_do_agente_desta_tela() -> void:
	_two_rooms(FLOOR_1)
	var agent: AgentCube = add_child_autofree(AGENT.instantiate())
	agent.global_position = FloorMap.center_of(LEFT)
	_map.look.follow([agent], agent)
	assert_eq(_look_of(LEFT).raised, 1.0, "a primeira sala já nasce certa")
	assert_eq(_look_of(RIGHT).raised, 0.0)
	assert_false(_look_of(RIGHT).fittings.visible, "cano não fica no ar sem parede")
	agent.global_position = FloorMap.center_of(RIGHT)
	_map.look.follow([agent], agent)
	assert_between(_look_of(RIGHT).raised, 0.01, 0.5, "sobe aos poucos")
	for i: int in int(RoomLook.RAISE_FRAMES):
		_map.look.follow([agent], agent)
	assert_eq(_look_of(LEFT).raised, 0.0)
	assert_eq(_look_of(RIGHT).raised, 1.0, "em 0,2 s")


func test_parado_no_vao_da_porta_nada_pisca() -> void:
	_two_rooms(FLOOR_1)
	var look: BunkerLook = _map.look
	var border: Vector3 = (FloorMap.center_of(LEFT) + FloorMap.center_of(RIGHT)) * 0.5
	var step: Vector3 = Vector3(BunkerLook.STEP_IN, 0.0, 0.0)
	assert_eq(look.next_room(LEFT, border + step * 0.8), LEFT, "ainda no vão")
	assert_eq(look.next_room(LEFT, border + step * 1.2), RIGHT, "entrou")
	assert_eq(look.next_room(RIGHT, border - step * 0.8), RIGHT, "voltou só até o vão")
	assert_eq(look.next_room(RIGHT, border - step * 1.2), LEFT)
	assert_eq(look.next_room(LEFT, Vector3.ZERO), LEFT, "fora do mapa fica como estava")


func test_apagao_apaga_as_lampadas_da_sala() -> void:
	_two_rooms(FLOOR_1)
	var agent: AgentCube = add_child_autofree(AGENT.instantiate())
	agent.global_position = FloorMap.center_of(LEFT)
	_map.look.follow([agent], agent)
	assert_eq(_lit(), 0, "sala fechada não gasta luz")
	_map.open_room(LEFT)
	assert_gt(_lit(), 0)
	_map.look.set_power(false)
	assert_eq(_lit(), 0)
	_map.look.set_power(true)
	assert_gt(_lit(), 0)


## O chão não recebe as lâmpadas da parede: a luz delas já vem calculada, e tem de acompanhá-las.
func test_luz_calculada_do_chao_acende_e_apaga_com_as_lampadas() -> void:
	_two_rooms(FLOOR_1)
	var agent: AgentCube = add_child_autofree(AGENT.instantiate())
	agent.global_position = FloorMap.center_of(LEFT)
	_map.look.follow([agent], agent)
	assert_eq(_floor_light(LEFT), [1.0], "chão e pintura juntos")
	assert_eq(_floor_light(RIGHT), [0.0], "sala vizinha, sem parede e sem lâmpada")
	_map.look.set_power(false)
	assert_eq(_floor_light(LEFT), [0.0])
	for node: Node in _look_of(LEFT).find_children("*", "SpotLight3D", true, false):
		assert_eq((node as SpotLight3D).light_cull_mask & RoomLook.FLOOR_LAYER, 0)
	assert_ne(MeteorRuins.SCENERY & RoomLook.FLOOR_LAYER, 0, "o Meteoro ainda queima o piso")


func test_luz_calculada_e_forte_embaixo_da_lampada_e_some_longe() -> void:
	var light: SpotLight3D = autofree(RoomLook.lamp(Color.WHITE, 1.9, 5.4))
	light.position.y = 1.8
	var under: float = RoomLook.light_at(light, Vector3.ZERO)
	assert_gt(under, 0.5)
	assert_between(RoomLook.light_at(light, Vector3(2.0, 0.0, 0.0)), 0.05, under * 0.7)
	assert_eq(RoomLook.light_at(light, Vector3(5.4, 0.0, 0.0)), 0.0)


## O reflexo é de cada sala; laboratório e metrô continuam com a água do andar inteiro.
func test_agua_do_bunker_conhece_a_sala_dela() -> void:
	_two_rooms(FLOOR_1)
	var agent: AgentCube = add_child_autofree(AGENT.instantiate())
	agent.global_position = FloorMap.center_of(LEFT)
	_map.look.follow([agent], agent)
	var here: ShaderMaterial = _water_in(LEFT)
	var next: ShaderMaterial = _water_in(RIGHT)
	assert_ne(here, next)
	assert_ne(here.get_shader_parameter("glow"), next.get_shader_parameter("glow"))
	assert_gt(here.get_shader_parameter("tube_count"), 0, "lâmpadas para refletir")
	assert_eq(here.get_shader_parameter("lit"), 1.0)
	assert_eq(next.get_shader_parameter("lit"), 0.0, "sem parede não há lâmpada para refletir")
	_map.look.set_power(false)
	assert_eq(here.get_shader_parameter("lit"), 0.0, "no apagão o reflexo some")
	_map.free()
	_two_rooms(load("res://data/floor_lab_1.tres"))
	assert_eq(_water_in(LEFT), _map.water)
	assert_eq(_water_in(RIGHT), _map.water)


## A linha d'água sai da profundidade da cena: um mapa dos móveis deixava de fora baú, posto de
## trabalho e tudo que chega depois de a sala estar montada.
func test_linha_da_agua_vale_para_tudo_que_encosta_nela() -> void:
	var hints: Array[String] = []
	for uniform: Dictionary in RoomLook.WATER.shader.get_shader_uniform_list():
		hints.append(uniform.name)
	assert_does_not_have(hints, "contact", "a água não depende de um mapa feito na montagem")
	assert_string_contains(RoomLook.WATER.shader.code, "hint_depth_texture")


func _water_in(cell: Vector2i) -> ShaderMaterial:
	for pool: MeshInstance3D in _map._waters:
		if pool.get_parent() == _map.room_node(cell):
			return pool.material_override as ShaderMaterial
	return null


## Os valores diferentes de "aceso" no chão e na pintura desta sala.
func _floor_light(cell: Vector2i) -> Array[float]:
	var found: Array[float] = []
	for node: Node in _look_of(cell).find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if part.layers != RoomLook.FLOOR_LAYER:
			continue
		var lit: float = (part.material_override as ShaderMaterial).get_shader_parameter("lit")
		if not lit in found:
			found.append(lit)
	return found


## O renderizador só aplica oito luzes de foco em cada malha: passando disso alguma some.
func test_nenhuma_sala_passa_do_limite_de_lampadas() -> void:
	var data: FloorData = FLOOR_1
	for layout: PackedStringArray in Shape.all_layouts():
		for turns: int in 4:
			var plan: FloorPlan = Shape.lone_plan(
				RoomLayouts.turned(layout, turns, turns % 2 == 1), 0
			)
			_map = FloorMap.new()
			add_child(_map)
			_map.build(plan, data)
			var spots: int = _map.find_children("*", "SpotLight3D", true, false).size()
			# Mais duas, das portas do fundo.
			assert_between(spots, 2, 6, "%s, giro %d" % [layout[0], turns])
			_map.free()


func test_pista_riscada_cabe_e_nada_fica_na_frente_dela() -> void:
	var data: FloorData = FLOOR_1
	var wide: float = (CodePanel.MAX_DIGIT - 1) * 0.36 + 0.2
	var hidden: String = ""
	for i: int in RoomLayouts.ROOMS.size():
		for turns: int in 4:
			var layout: PackedStringArray = RoomLayouts.turned(
				RoomLayouts.ROOMS[i], turns, turns % 2 == 1
			)
			var plan: FloorPlan = Shape.lone_plan(layout, 4)
			var room: FloorRoom = plan.rooms[LEFT]
			room.number = i
			room.feature = &"marks"
			plan.links.resize(0)
			_map = FloorMap.new()
			add_child(_map)
			_map.build(plan, data)
			var clue: Clue = Clue.make(Clue.Kind.MARKS, CodePanel.MAX_DIGIT)
			_map.look.hang(clue, room, _map.room_node(LEFT))
			var look: RoomLook = _look_of(LEFT)
			assert_eq(clue.get_parent(), look.fittings, "desce com a parede")
			for node: Node in look.fittings.find_children("*", "MeshInstance3D", true, false):
				if clue.is_ancestor_of(node):
					continue
				var mesh: MeshInstance3D = node as MeshInstance3D
				var place: Transform3D = (
					clue.global_transform.affine_inverse() * mesh.global_transform
				)
				for corner: Vector3 in mesh.mesh.get_faces():
					var at: Vector3 = place * corner
					if absf(at.x) < wide * 0.5 and at.y > 0.6 and at.y < 1.65 and at.z > 0.0:
						hidden += "\nsala %d, giro %d: %s" % [i, turns, at]
						break
			_map.free()
	assert_eq(hidden, "")


func test_desenhar_a_sala_nao_gasta_sorteio() -> void:
	seed(7)
	var next: int = randi()
	seed(7)
	_two_rooms(FLOOR_1)
	assert_eq(randi(), next, "no online, cada máquina tem de sortear igual")


func test_laboratorio_e_metro_continuam_com_o_desenho_antigo() -> void:
	for path: String in ["res://data/floor_lab_1.tres", "res://data/floor_subway_1.tres"]:
		_two_rooms(load(path), &"marks")
		assert_true(_map.look is PlainLook, path)
		var clue: Clue = Clue.make(Clue.Kind.MARKS, 3)
		_map.look.hang(clue, _map.plan.rooms[LEFT], _map.room_node(LEFT))
		assert_eq(FloorMap.cell_of(clue.global_position), LEFT, "a pista fica na sala dela")
		_map.free()


func _lit() -> int:
	var count: int = 0
	for light: Node in _map.find_children("*", "SpotLight3D", true, false):
		count += int((light as SpotLight3D).is_visible_in_tree())
	return count
