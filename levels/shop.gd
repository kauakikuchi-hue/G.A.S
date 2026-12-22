class_name Shop
extends Node3D
## Loja da run: ofertas no chão e uma base para seguir em frente.

## Direita e baixo da tela, na câmera isométrica.
const SCREEN_RIGHT: Vector3 = Vector3(0.7071, 0, -0.7071)
const SCREEN_DOWN: Vector3 = Vector3(0.7071, 0, 0.7071)
const SPACING: float = 3.0
const PAD_DISTANCE: float = 5.0

@export var data: ShopData

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _agent: AgentCube
var _stands: Array[ShopStand] = []
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	_sfx.stream = SfxSynth.make_click()
	_sfx.pitch_scale = 0.6
	add_child(_sfx)


func is_open() -> bool:
	return not _stands.is_empty()


func stands() -> Array[ShopStand]:
	return _stands


## Os itens servem a alguém de `team`; quem compra é o agente controlado.
func open(agent: AgentCube, exit_title: String, team: Array[AgentCube] = []) -> void:
	close()
	_agent = agent
	var buyers: Array[AgentCube] = [agent]
	if not team.is_empty():
		buyers = team
	var offers: Array[ShopItem] = data.pick(buyers, rng)
	for i: int in offers.size():
		var offset: float = (i - (offers.size() - 1) * 0.5) * SPACING
		var stand: ShopStand = _add(offers[i].display_name, SCREEN_RIGHT * offset, offers[i])
		stand.triggered.connect(_on_bought.bind(stand))
	_add(exit_title, SCREEN_DOWN * PAD_DISTANCE, null).triggered.connect(close)


## O jogador trocou de agente: as compras passam a ser para o novo.
func set_agent(agent: AgentCube) -> void:
	_agent = agent
	for stand: ShopStand in _stands:
		stand.set_agent(agent)


func close() -> void:
	for stand: ShopStand in _stands:
		stand.queue_free()
	_stands.clear()


func _add(title: String, pos: Vector3, item: ShopItem) -> ShopStand:
	var stand: ShopStand = ShopStand.new()
	stand.setup(_agent, title, data.buy_frames, item)
	stand.position = pos
	add_child(stand)
	_stands.append(stand)
	return stand


func _on_bought(stand: ShopStand) -> void:
	if not ShopData.buy(_agent, stand.item):
		return
	_sfx.play()
	HitSpark.spawn(self, stand.global_position + Vector3.UP * 0.4, ShopStand.TECH, 1.2)
	_stands.erase(stand)
	stand.queue_free()
