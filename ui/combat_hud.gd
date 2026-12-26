class_name CombatHud
extends CanvasLayer
## A HUD da missão: os cartões da equipe, a ordem em vigor, onde se está, o dinheiro, os avisos e
## a borda vermelha de dano. `HudLayout` diz o lugar de cada peça.

const LOW_HEALTH: float = 0.3
## Segundos que um aviso fica grande na tela.
const NOTICE_TIME: float = 4.0
const ALLIES: int = Squad.SIZE - 1

@export var player_path: NodePath
@export var director_path: NodePath
@export var squad_path: NodePath = ^"../Squad"

## Os controles de toque estão na tela.
var touch: bool = DisplayServer.is_touchscreen_available()

var _hurt: float = 0.0
var _radio: HeroRadio
var _showing: Tween

@onready var _overlay: ColorRect = $Hurt
@onready var _notice: Label = $Notice
@onready var _place: Label = $Place
@onready var _money: Label = $Money
@onready var _ability: Control = $AbilityTouch
@onready var _player: AgentCube = get_node(player_path)
@onready var _squad: Squad = get_node(squad_path)


func _ready() -> void:
	add_to_group(ShopScreen.HUD)
	_player.damageable.damaged.connect(_on_damaged)
	_squad.view_changed.connect(_bind)
	_look_at_mine.call_deferred()
	for card: HudCard in find_children("*", "HudCard", false):
		card.squad = _squad
	get_viewport().size_changed.connect(arrange)
	var director: Node = get_node(director_path)
	if director is BunkerDirector:
		_radio = (director as BunkerDirector).radio
	_add_radio_and_keys()
	arrange()
	if director is WaveDirector:
		(director as WaveDirector).wave_started.connect(_on_wave)
	elif director is BunkerDirector:
		(director as BunkerDirector).announced.connect(_on_announced.bind(director))


func _add_radio_and_keys() -> void:
	var keys: KeyTag = KeyTag.new()
	keys.name = "Keys"
	keys.radio = _radio
	var panel: RadioPanel = RadioPanel.new()
	panel.name = "Radio"
	panel.radio = _radio
	for piece: HudCard in [keys, panel] as Array[HudCard]:
		piece.squad = _squad
		add_child(piece)


## Põe cada peça no lugar desta tela.
func arrange() -> void:
	var map: Vector2 = Minimap.SPACE if has_node("Minimap") else Vector2.ZERO
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var spots: Dictionary[StringName, Rect2] = HudLayout.places(screen, touch, map)
	for piece_name: StringName in spots:
		var piece: Control = get_node_or_null(NodePath(piece_name))
		if piece:
			piece.position = spots[piece_name].position
			piece.size = spots[piece_name].size


## Os quatro cartões de aliado, na ordem dos números.
func allies() -> Array[AllyCard]:
	var cards: Array[AllyCard] = []
	for i: int in ALLIES:
		cards.append(get_node("Ally%d" % (i + 1)))
	return cards


## O nome do andar ou da onda, no canto do alto.
func set_place(text: String) -> void:
	_place.text = text


## Escreve grande no alto da tela, por um tempo.
func announce(text: String) -> void:
	_notice.text = text
	_notice.pivot_offset = _notice.size * 0.5
	_notice.scale = Vector2.ONE * 1.8
	_notice.modulate.a = 1.0
	if _showing:
		_showing.kill()
	_showing = _notice.create_tween()
	_showing.tween_property(_notice, "scale", Vector2.ONE, 0.35)
	_showing.tween_interval(NOTICE_TIME)
	_showing.tween_property(_notice, "modulate:a", 0.0, 0.4)


func _look_at_mine() -> void:
	_bind(_squad.party.viewed())


## O jogador trocou de agente.
func _bind(agent: AgentCube) -> void:
	_player.damageable.damaged.disconnect(_on_damaged)
	_player = agent
	_player.damageable.damaged.connect(_on_damaged)
	_hurt = 0.0


func _process(delta: float) -> void:
	_hurt = move_toward(_hurt, 0.0, delta * 2.2)
	var low: float = 0.0
	var life: Damageable = _player.damageable
	if life.health <= life.max_health * LOW_HEALTH:
		low = 0.3 + 0.12 * sin(Time.get_ticks_msec() / 130.0)
	var red: float = maxf(_hurt, low)
	_overlay.visible = red > 0.0
	(_overlay.material as ShaderMaterial).set_shader_parameter("strength", red)
	_money.text = "$ %d" % _player.wallet.money
	# O 1 troca a formação e o 3 tem o rádio; os outros só têm o botão quando a tecla E faz algo.
	var number: int = _player.number()
	var has_use: bool = number == Squad.LEADER or HudDraw.ability(_player).has_wait()
	if number == HeroRadio.CALLER and _radio and _radio.is_useful():
		has_use = true
	_ability.visible = touch and has_use


func _on_damaged(_attack: AttackData, _dir: Vector3, _point: Vector3) -> void:
	_hurt = 0.9


func _on_wave(number: int) -> void:
	set_place("ONDA %d" % number)
	announce("ONDA %d" % number)


func _on_announced(text: String, director: BunkerDirector) -> void:
	set_place(director.data_now().display_name)
	announce(text)
