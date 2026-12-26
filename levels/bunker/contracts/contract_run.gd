class_name ContractRun
extends Node3D
## O contrato durante a missão: põe a testemunha ou o tonel no andar 2, vê se saiu de lá com a
## equipe, e mostra a linha do serviço na tela. O dinheiro é do ContractBoard.

const UNTIE: WorkKind = preload("res://data/contracts/untie.tres")
## Andar em que o serviço acontece, contado do zero.
const FLOOR: int = 1
const WITNESS: StringName = &"witness"
const BARREL: StringName = &"barrel"
## Do meio da sala até o canto da testemunha.
const CORNER: float = 6.0
const LINE_SIZE: Vector2 = Vector2(260.0, 22.0)
const END_SIZE: Vector2 = Vector2(760.0, 34.0)

var witness: Witness
var barrel: GasBarrel
## Onde ela está amarrada; nulo sem esse serviço ou depois de solta.
var ties: Station

var _director: BunkerDirector
var _body: WitnessBody
var _dead: bool = false
var _left_behind: bool = false
## O gás do tonel, para mostrar já no andar de baixo.
var _toast: bool = false
var _ended: bool = false
var _hud: CanvasLayer = CanvasLayer.new()
var _line: Label = Label.new()


func setup(director: BunkerDirector) -> ContractRun:
	_director = director
	name = "Contract"
	_hud.add_to_group(ShopScreen.HUD)
	add_child(_hud)
	_line.theme = MenuStyle.theme()
	_line.size = LINE_SIZE
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("font_size", 15)
	_line.add_theme_color_override("font_outline_color", MenuStyle.OUTLINE)
	_line.add_theme_constant_override("outline_size", 6)
	_hud.add_child(_line)
	return self


## A sala que este andar precisa guardar para o serviço, a mais longe do caminho.
func features(floor_index: int) -> Array[StringName]:
	var id: StringName = ContractBoard.job().id
	if floor_index == FLOOR and id in [WITNESS, BARREL] and not ContractBoard.done:
		return [id]
	return []


## Se este andar começa no escuro.
func is_dark(floor_index: int) -> bool:
	return floor_index == 0 and ContractBoard.risk().dark


## Com o andar montado, põe o objeto do serviço na sala dele.
func furnish() -> void:
	var room: FloorRoom = _director.plan.room_with(WITNESS)
	if room:
		_tie_witness(room.cell)
	room = _director.plan.room_with(BARREL)
	if room:
		barrel = GasBarrel.new().setup(_director.squad, _director.map)
		add_child(barrel)
		barrel.global_position = barrel.landing(_director.map.spots(room.cell, "s")[0])


## O elevador desce, com o andar ainda de pé: vale o que está lá embaixo com a equipe.
func leave_floor() -> void:
	if barrel:
		ContractBoard.done = barrel.cell() == _director.plan.exit
		_left_behind = not ContractBoard.done
		if ContractBoard.done:
			_share_gas()
		remove_child(barrel)
		barrel.queue_free()
		barrel = null
	if witness or ties:
		ContractBoard.done = witness != null and witness.is_alive()
		_left_behind = witness == null
	for left: Node in [witness, ties]:
		if is_instance_valid(left):
			left.queue_free()
	witness = null
	ties = null


## A sala fechou com a equipe dentro: a testemunha não fica do lado de fora.
func gather(spot: Vector3) -> void:
	if witness and witness.is_alive():
		var cell: Vector2i = FloorMap.cell_of(spot)
		if FloorMap.cell_of(witness.global_position) != cell:
			witness.global_position = spot


## A testemunha andando com a equipe; nulo sem ela.
func walker() -> Node3D:
	return witness if witness and witness.is_alive() else null


func heal(amount: float) -> void:
	if witness:
		witness.life.heal(amount)


## A sala do objetivo no mapa, se a equipe já a viu; fora do mapa se não há.
func shown_cell() -> Vector2i:
	var at: Vector3 = Vector3.INF
	if barrel:
		at = barrel.global_position
	elif witness and witness.is_alive():
		at = witness.global_position
	elif is_instance_valid(ties):
		at = ties.global_position
	if not at.is_finite() or not _director.map.is_open(FloorMap.cell_of(at)):
		return Vector2i(-9, -9)
	return FloorMap.cell_of(at)


func text() -> String:
	var job: ContractJob = ContractBoard.job()
	if not ContractBoard.is_signed() or not job.id in [WITNESS, BARREL]:
		return ""
	return "%s: %s" % [job.title, _state()]


## A linha do fim da missão.
static func receipt(won: bool) -> String:
	if not won or not ContractBoard.is_signed():
		return ""
	var job: ContractJob = ContractBoard.job()
	if ContractBoard.pay(won) == 0:
		return "%s: NÃO ENTREGUE" % job.title
	var extra: String = " + %d TREINO" % job.training if job.training > 0 else ""
	return "%s: $ %d%s" % [job.title, ContractBoard.pay(won), extra]


func _state() -> String:
	if ContractBoard.done:
		return "ENTREGUE"
	if _dead:
		return "MORTA"
	if witness:
		return "%d%%" % ceili(100.0 * witness.life.health / witness.life.max_health)
	if barrel:
		return "NAS COSTAS" if barrel.is_carried() else "NO CHÃO"
	if _left_behind or _director.floor_index > FLOOR:
		return "FICOU"
	return "PRESA" if is_instance_valid(ties) else "ANDAR 2"


func _physics_process(_delta: float) -> void:
	if _toast:
		_toast = false
		for agent: AgentCube in _director.squad.standing():
			RoomPrizes.show_gas(_director, agent)
	if witness:
		var here: Vector2i = FloorMap.cell_of(_director.squad.player.global_position)
		var away: Vector2i = FloorMap.cell_of(witness.global_position) - here
		witness.visible = away.length_squared() <= 2
	if _director.stage == BunkerDirector.Stage.LEAVING and not _ended:
		_ended = true
		_show_receipt()


func _process(_delta: float) -> void:
	var place: Control = _director.get_node_or_null("../CombatHud/Place") as Control
	if place:
		_line.position = place.position + Vector2(0.0, place.size.y - 2.0)
	var next: String = "" if _ended else text()
	if next != _line.text:
		_line.text = next
		var bad: bool = _dead or _left_behind
		_line.add_theme_color_override("font_color", HudDraw.RED if bad else MenuStyle.DIM)


func _tie_witness(cell: Vector2i) -> void:
	_body = WitnessBody.new()
	_body.tie()
	ties = Station.new().setup(_director.squad, UNTIE)
	ties.prop.add_child(_body)
	ties.put(_director.map, _corner(cell), [] as Array[Vector2i])
	ties.done.connect(_free_witness)


## O canto livre mais longe das portas da sala.
func _corner(cell: Vector2i) -> Vector3:
	var middle: Vector3 = FloorMap.center_of(cell)
	var best: Vector3 = middle
	for x: float in [-CORNER, CORNER]:
		for z: float in [-CORNER, CORNER]:
			var spot: Vector3 = middle + Vector3(x, 0.0, z)
			if best == middle and not _director.map.grid.is_blocked(PathGrid.tile_of(spot)):
				best = spot
	return best


func _free_witness() -> void:
	witness = Witness.new().setup(_director.squad, _body)
	add_child(witness)
	witness.global_position = ties.place.spot()
	witness.silenced.connect(_on_silenced)
	ties.queue_free()
	ties = null
	Sfx.once(self, &"tear", -8.0)


func _on_silenced() -> void:
	_dead = true
	_director.announced.emit("TESTEMUNHA CALADA")


func _share_gas() -> void:
	_toast = true
	for agent: AgentCube in _director.squad.members:
		if not _director.squad.is_lost(agent):
			for i: int in ContractBoard.job().gas_uses:
				agent.gas.state.gain_use()


func _show_receipt() -> void:
	var line: String = receipt(_director.won)
	if line.is_empty():
		return
	var over: CanvasLayer = CanvasLayer.new()
	# Por cima do escurecer do fim.
	over.layer = 6
	add_child(over)
	var label: Label = MenuStyle.painted(line, 30)
	over.add_child(label)
	label.reset_size()
	label.position.x = (get_viewport().get_visible_rect().size.x - label.size.x) * 0.5
	label.position.y = 74.0
	label.modulate.a = 0.0
	label.create_tween().tween_property(label, "modulate:a", 1.0, 0.25)
