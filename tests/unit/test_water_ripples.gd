extends GutTest
## Quem mexe na água do andar. As ondas em si são contadas na placa de vídeo, que os testes sem tela
## não têm; aqui vale o que é mandado para ela.

const Shape: GDScript = preload("res://tests/unit/test_room_shape.gd")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const FLOOR_2: FloorData = preload("res://data/floor_2.tres")
const FLOOR_1: FloorData = preload("res://data/floor_1.tres")
const HOME: Vector2i = Vector2i(1, 1)

var _map: FloorMap


func before_each() -> void:
	_map = FloorMap.new()
	add_child(_map)
	_map.build(Shape.lone_plan(RoomLayouts.ROOMS[0], 0), FLOOR_2)
	_map.open_room(HOME)


func after_each() -> void:
	PathGrid.current = null
	_map.free()


## Um agente parado no meio da sala, já conhecido pela água.
func _agent_in(ripples: WaterRipples) -> AgentCube:
	var agent: AgentCube = add_child_autofree(AGENT.instantiate())
	agent.process_mode = Node.PROCESS_MODE_DISABLED
	agent.global_position = FloorMap.center_of(HOME)
	ripples._follow(agent, true, 1.0)
	return agent


## Anda `far` metros em passos de `each` por quadro e devolve as pancadas de pé no chão.
func _steps(ripples: WaterRipples, agent: AgentCube, far: float, each: float) -> int:
	ripples.drops.clear()
	for i: int in roundi(far / each):
		agent.global_position.x += each
		ripples._follow(agent, true, 1.0)
	var feet: int = 0
	for drop: Vector4 in ripples.drops:
		feet += int(is_equal_approx(drop.w, WaterRipples.STEP_PUSH))
	return feet


func test_so_ha_ondas_enquanto_ha_agua() -> void:
	assert_null(WaterRipples.current)
	WaterRipples.splash(Vector3.ZERO, 1.0, 1.0)
	_map.set_water(0.02)
	assert_not_null(WaterRipples.current)
	var first: WaterRipples = WaterRipples.current
	_map.set_water(0.022)
	assert_eq(WaterRipples.current, first, "o alagamento sobe a mesma água")
	_map.set_water(0.0)
	await wait_physics_frames(2)
	assert_null(WaterRipples.current)


func test_cada_passo_mexe_na_agua_e_parado_nao() -> void:
	_map.set_water(0.02)
	var ripples: WaterRipples = WaterRipples.current
	var agent: AgentCube = _agent_in(ripples)
	assert_eq(_steps(ripples, agent, 4.1, 0.05), 5, "um a cada 0,8 m")
	ripples.drops.clear()
	for i: int in 60:
		ripples._follow(agent, true, 1.0)
	assert_eq(ripples.drops.size(), 0, "parado a água sossega")


func test_correndo_o_corpo_tambem_arrasta_agua() -> void:
	_map.set_water(0.02)
	var ripples: WaterRipples = WaterRipples.current
	var agent: AgentCube = _agent_in(ripples)
	_steps(ripples, agent, 0.5, 0.01)
	assert_eq(ripples.drops.size(), 0, "devagar, só os passos")
	_steps(ripples, agent, 0.5, 0.08)
	assert_gt(ripples.drops.size(), 4, "correndo, um rastro")


func test_pes_alternam_os_lados() -> void:
	_map.set_water(0.02)
	var ripples: WaterRipples = WaterRipples.current
	var agent: AgentCube = _agent_in(ripples)
	_steps(ripples, agent, 1.7, 0.01)
	var middle: float = agent.global_position.z
	assert_eq(ripples.drops.size(), 2)
	assert_lt((ripples.drops[0].y - middle) * (ripples.drops[1].y - middle), 0.0)


func test_quem_tomba_espirra_uma_vez_e_quem_muda_de_lugar_nao() -> void:
	_map.set_water(0.02)
	var ripples: WaterRipples = WaterRipples.current
	var agent: AgentCube = _agent_in(ripples)
	agent.global_position.x += 5.0
	ripples._follow(agent, true, 1.0)
	assert_eq(ripples.drops.size(), 0, "posto em outro lugar")
	for i: int in 60:
		ripples._follow(agent, false, 1.0)
	assert_eq(ripples.drops.size(), 1)
	assert_eq(ripples.drops[0].w, WaterRipples.FALL_PUSH)


func test_explosao_e_golpe_mexem_na_agua() -> void:
	_map.set_water(0.02)
	var ripples: WaterRipples = WaterRipples.current
	GasFx.ring(_map, FloorMap.center_of(HOME), 2.4)
	assert_eq(ripples.drops.size(), 1)
	HitSpark.spawn(_map, FloorMap.center_of(HOME))
	assert_eq(ripples.drops.size(), 2)
	assert_gt(ripples.drops[0].z, ripples.drops[1].z, "a explosão é a maior")


func test_a_onda_bate_no_que_e_solido() -> void:
	var solid: Image = WaterRipples.solid_of(_map)
	var fine: int = WaterRipples.SOLID_FINE
	var room: FloorRoom = _map.plan.rooms[HOME]
	for y: int in FloorMap.CELL:
		for x: int in FloorMap.CELL:
			var tile: Vector2i = (HOME * FloorMap.CELL + Vector2i(x, y)) * fine
			var hard: bool = RoomLayouts.is_solid(FloorMap.letter_at(_map.plan, room, x, y))
			var middle: float = solid.get_pixelv(tile + Vector2i.ONE * (fine / 2)).r
			if (middle > 0.5) != hard:
				fail_test("quadrado %d,%d" % [x, y])
				return
	pass_test("paredes, caixas e máquinas")
